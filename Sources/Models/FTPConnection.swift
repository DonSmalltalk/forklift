import Foundation
import Network

/// Manages a single FTP connection lifecycle using the Network framework.
actor FTPConnection {
    let id = UUID()
    let server: String
    let port: Int
    let username: String
    let password: String
    let isAnonymous: Bool

    private var controlConnection: NWConnection?
    private var dataConnection: NWConnection?
    private var connected: Bool = false

    var isOpen: Bool { connected }

    init(server: String, port: Int, username: String, password: String, isAnonymous: Bool = false) {
        self.server = server
        self.port = port
        self.username = isAnonymous ? "anonymous" : username
        self.password = password
        self.isAnonymous = isAnonymous
    }

    func connect() async throws {
        print("[FTPConnection] Connecting to \(server):\(port) as \(username) (anonymous=\(isAnonymous))")
        let host = NWEndpoint.Host(server)
        let portVal = NWEndpoint.Port(integerLiteral: UInt16(port))
        let conn = NWConnection(host: host, port: portVal, using: .tcp)
        controlConnection = conn

        print("[FTPConnection] Waiting for TCP connection...")
        try await waitForConnection(conn)
        print("[FTPConnection] TCP connected!")

        // Read welcome message (should start with 220)
        let welcome = try await readFromConnection(conn)
        print("[FTPConnection] Welcome: \(welcome?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "none")")

        // Validate welcome message is a positive response (220)
        guard let welcomeCode = getResponseCode(welcome ?? "") else {
            throw FTPError.protocolError("Invalid welcome message from server")
        }
        guard welcomeCode == 220 else {
            throw FTPError.connectionFailed("Server rejected connection: \(welcome ?? "unknown")")
        }

        // Send USER command
        print("[FTPConnection] Sending USER \(username)")
        let userResponse = try await sendAndReceive(conn, "USER \(username)")
        print("[FTPConnection] USER response: \(userResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

        // Check USER response
        guard let userCode = getResponseCode(userResponse) else {
            throw FTPError.protocolError("Invalid USER response from server")
        }
        // 230 = user logged in, 331 = password required
        guard userCode == 230 || userCode == 331 else {
            throw FTPError.connectionFailed("USER rejected: \(userResponse)")
        }

        // Send PASS command (even for anonymous, most servers require an email)
        if !isAnonymous || userCode == 331 {
            let passToSend = isAnonymous ? "anonymous@test.com" : password
            print("[FTPConnection] Sending PASS (hidden)")
            let passResponse = try await sendAndReceive(conn, "PASS \(passToSend)")
            print("[FTPConnection] PASS response: \(passResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

            guard let passCode = getResponseCode(passResponse) else {
                throw FTPError.protocolError("Invalid PASS response from server")
            }
            // 230 = login successful, 530 = login failed
            guard passCode == 230 else {
                throw FTPError.connectionFailed("Authentication failed: \(passResponse)")
            }
        } else {
            print("[FTPConnection] Server accepted anonymous without password")
        }

        // Set working directory to root
        print("[FTPConnection] Sending PWD")
        let pwdResponse = try await sendAndReceive(conn, "PWD")
        print("[FTPConnection] PWD response: \(pwdResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

        connected = true
        print("[FTPConnection] Connection established!")
    }

    /// Extracts the 3-digit FTP response code from a response string
    private func getResponseCode(_ response: String) -> Int? {
        let trimmed = response.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 3 else { return nil }
        let codeStr = String(trimmed.prefix(3))
        return Int(codeStr)
    }

    private func waitForConnection(_ conn: NWConnection) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            let contState = ContinuationState()
            conn.stateUpdateHandler = { newState in
                let resumed = contState.tryMarkResumed()
                guard resumed else { return }
                switch conn.state {
                case .ready:
                    print("[FTPConnection] TCP state: ready")
                    continuation.resume()
                case .failed(let err):
                    print("[FTPConnection] TCP state: failed - \(err)")
                    continuation.resume(throwing: FTPError.connectionFailed(err.localizedDescription))
                case .cancelled:
                    print("[FTPConnection] TCP state: cancelled")
                    continuation.resume(throwing: FTPError.connectionFailed("Connection cancelled"))
                case .waiting(let err):
                    print("[FTPConnection] TCP state: waiting - \(err.localizedDescription)")
                case .preparing:
                    print("[FTPConnection] TCP state: preparing")
                default:
                    break
                }
            }

            // Start the connection
            conn.start(queue: .global())

            // Timeout after 30 seconds
            Task {
                try? await Task.sleep(nanoseconds: 30_000_000_000)
                let acquired = contState.tryMarkResumed()
                if acquired {
                    conn.cancel()
                    continuation.resume(throwing: FTPError.connectionFailed("Connection timed out after 30 seconds"))
                }
            }
        }
    }

    private func sendAndReceive(_ conn: NWConnection, _ command: String) async throws -> String {
        guard let data = (command + "\r\n").data(using: .utf8) else {
            throw FTPError.protocolError("Failed to encode command as UTF-8")
        }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            conn.send(content: data, completion: .contentProcessed { error in
                if let e = error {
                    continuation.resume(throwing: e)
                } else {
                    continuation.resume()
                }
            })
        }
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms for server to process
        let response = try await readFromConnection(conn) ?? ""
        return response
    }

    /// Sends a command without reading the response. Use for commands where
    /// the response is read separately (e.g., LIST where data goes over data channel).
    private func sendCommand(_ conn: NWConnection, _ command: String) async throws {
        guard let data = (command + "\r\n").data(using: .utf8) else {
            throw FTPError.protocolError("Failed to encode command as UTF-8")
        }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            conn.send(content: data, completion: .contentProcessed { error in
                if let e = error {
                    continuation.resume(throwing: e)
                } else {
                    continuation.resume()
                }
            })
        }
    }

    private func readFromConnection(_ conn: NWConnection, timeoutNanoseconds: UInt64 = 30_000_000_000) async throws -> String? {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<String?, Error>) in
            let state = ContinuationState()

            // Read whatever data is available — minimum 1 byte, up to 8KB.
            // The NWConnection receive API delivers data through the completion
            // handler. If the connection already has buffered data it may fire
            // the handler synchronously (inline), which is safe because
            // ContinuationState.tryMarkResumed() prevents double-resume.
            conn.receive(minimumIncompleteLength: 1, maximumLength: 8192) { data, _, _, error in
                // This callback fires on the network queue. We delegate to
                // handleReceiveResult which uses tryMarkResumed to ensure
                // exactly one resume regardless of thread.
                let resumed = state.tryMarkResumed()
                if !resumed {
                    // Already timed out — nothing to do.
                    return
                }
                if let error = error {
                    continuation.resume(throwing: error)
                } else if let d = data, let str = String(data: d, encoding: .utf8) {
                    continuation.resume(returning: str)
                } else {
                    continuation.resume(returning: nil)
                }
            }

            // Timeout task — fires after the specified interval and cancels
            // the connection if no data arrived. The conn.receive callback
            // and the timeout race on state.tryMarkResumed(); the first one
            // to call it wins, and the other becomes a no-op.
            Task {
                do {
                    try await Task.sleep(nanoseconds: timeoutNanoseconds)
                    // Sleep returned — timeout fired. Try to cancel the
                    // connection and report the timeout, but only if the
                    // receive callback hasn't already consumed the continuation.
                    let acquired = state.tryMarkResumed()
                    if acquired {
                        conn.cancel()
                        continuation.resume(throwing: FTPError.connectionFailed("Read timed out after \(timeoutNanoseconds / 1_000_000) seconds"))
                    }
                } catch {
                    // Task was cancelled — the receive callback fired in time.
                }
            }
        }
    }

    func listDirectory(at path: String) async throws -> [FTPPathComponent] {
        guard connected, let ctrlConn = controlConnection else {
            print("[FTPConnection] listDirectory failed: not connected")
            throw FTPError.notConnected
        }

        print("[FTPConnection] Listing directory: \(path)")

        // Enter passive mode
        print("[FTPConnection] Sending PASV...")
        let pasvStr = try await sendAndReceive(ctrlConn, "PASV")
        print("[FTPConnection] PASV response: \(pasvStr.trimmingCharacters(in: .whitespacesAndNewlines))")

        // Parse PASV response
        guard let (dataHostStr, dataPort) = parsePASV(pasvStr) else {
            print("[FTPConnection] Failed to parse PASV response")
            throw FTPError.protocolError("Could not parse PASV: \(pasvStr)")
        }
        print("[FTPConnection] Data connection will be: \(dataHostStr):\(dataPort)")

        // Open data connection
        let dataHost = NWEndpoint.Host(dataHostStr)
        let dataPortVal = NWEndpoint.Port(integerLiteral: UInt16(dataPort))
        let dataConn = NWConnection(host: dataHost, port: dataPortVal, using: .tcp)
        dataConnection = dataConn

        // Wait for data connection
        print("[FTPConnection] Connecting to data channel...")
        try await waitForConnection(dataConn)
        print("[FTPConnection] Data channel connected!")

        // Send LIST command — use sendCommand (not sendAndReceive) so we don't
        // consume the control response before the data connection delivers the listing.
        // The server sends the listing data on dataConn while also sending control
        // responses on ctrlConn. We read dataConn first, then the control response.
        let listPath = path.isEmpty ? "/" : path
        print("[FTPConnection] Sending LIST \(listPath)...")
        try await sendCommand(ctrlConn, "LIST \(listPath)")

        // Read listing from data channel. Server sends listing here; control
        // response (150/226) arrives on ctrlConn concurrently but we don't
        // read ctrlConn until after dataConn closes.
        print("[FTPConnection] Reading directory listing...")
        var listingData = Data()
        var receivedData = false
        for i in 0..<200 {
            guard let chunk = try await readFromConnection(dataConn) else {
                break
            }
            receivedData = true
            if let d = chunk.data(using: .utf8) { listingData.append(d) }
            print("[FTPConnection] Received \(chunk.count) bytes (chunk \(i+1))")
            if chunk.count < 8192 { break }
        }
        if !receivedData {
            print("[FTPConnection] No data received on data channel")
        }

        dataConn.cancel()
        dataConnection = nil

        // Read control response (may include the 150 preliminary + 226 final;
        // exact format doesn't matter since we just return the listing)
        let finalResponse = try await readFromConnection(ctrlConn)
        print("[FTPConnection] LIST final response: \(finalResponse?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "none")")

        let listing = String(data: listingData, encoding: .utf8) ?? ""
        print("[FTPConnection] Total listing data: \(listingData.count) bytes")
        let components = parseUnixListing(listing)
        print("[FTPConnection] Parsed \(components.count) items")
        return components
    }

    private func parsePASV(_ response: String) -> (String, UInt16)? {
        let pattern = #"(\d+),(\d+),(\d+),(\d+),(\d+),(\d+)"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: response, range: NSRange(response.startIndex..., in: response)) else {
            return nil
        }
        guard let h1Range = Range(match.range(at: 1), in: response),
              let h2Range = Range(match.range(at: 2), in: response),
              let h3Range = Range(match.range(at: 3), in: response),
              let h4Range = Range(match.range(at: 4), in: response),
              let p1Range = Range(match.range(at: 5), in: response),
              let p2Range = Range(match.range(at: 6), in: response),
              let p1 = Int(response[p1Range]),
              let p2 = Int(response[p2Range]) else {
            return nil
        }
        let port = p1 * 256 + p2
        guard port >= 0 && port <= 65535 else { return nil }
        return ("\(response[h1Range]).\(response[h2Range]).\(response[h3Range]).\(response[h4Range])", UInt16(port))
    }

    private func parseUnixListing(_ listing: String) -> [FTPPathComponent] {
        var components: [FTPPathComponent] = []
        let lines = listing.components(separatedBy: "\n")
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            // Unix LIST format: perms links owner group size month day time name
            // Name can contain spaces, so we split and rejoin from field 8 onward
            let parts = trimmed.split(separator: " ", omittingEmptySubsequences: true)

            // Need at least 9 fields: perms(1) links(2) owner(3) group(4) size(5) month(6) day(7) time(8) name(9+)
            guard parts.count >= 9 else {
                // Try alternate format: permissions size month day year name (for older servers)
                guard parts.count >= 6 else { continue }
                let perms = String(parts[0])
                guard perms.count >= 1 else { continue }
                let isDir = perms.hasPrefix("d")

                // Try to parse size (field 1 or 4 depending on format)
                var size: Int64 = 0
                if let sz = Int64(parts[1]) {
                    size = sz
                } else if parts.count >= 5, let sz = Int64(parts[4]) {
                    size = sz
                }

                // Name is fields after the date fields (3-5 depending on format)
                let nameIndex = parts.count >= 7 ? 6 : 3
                let name = parts[nameIndex...].joined(separator: " ")
                components.append(FTPPathComponent(name: name, isDirectory: isDir, size: size))
                continue
            }

            let perms = String(parts[0])
            let sizeStr = parts[4]
            let name = parts[8...].joined(separator: " ")
            let isDir = perms.hasPrefix("d")
            let size = Int64(sizeStr) ?? 0
            components.append(FTPPathComponent(name: name, isDirectory: isDir, size: size))
        }
        return components
    }

    func disconnect() async {
        if let ctrlConn = controlConnection {
            _ = try? await sendAndReceive(ctrlConn, "QUIT")
            ctrlConn.cancel()
        }
        dataConnection?.cancel()
        dataConnection = nil
        controlConnection = nil
        connected = false
    }

    func deleteItem(at path: String, isDirectory: Bool) async throws {
        guard connected, let ctrlConn = controlConnection else { throw FTPError.notConnected }
        if isDirectory {
            _ = try await sendAndReceive(ctrlConn, "RMD \(path)")
        } else {
            _ = try await sendAndReceive(ctrlConn, "DELE \(path)")
        }
    }

    func createFolder(at path: String) async throws {
        guard connected, let ctrlConn = controlConnection else { throw FTPError.notConnected }
        _ = try await sendAndReceive(ctrlConn, "MKD \(path)")
    }

    func copyItem(from sourcePath: String, to destPath: String, isDirectory: Bool) async throws {
        guard connected, let _ = controlConnection else { throw FTPError.notConnected }
        if isDirectory {
            throw FTPError.protocolError("Directory copy not supported over FTP")
        }
        throw FTPError.protocolError("FTP server-side copy not supported")
    }

    func moveItem(from sourcePath: String, to destPath: String, isDirectory: Bool) async throws {
        guard connected, let ctrlConn = controlConnection else { throw FTPError.notConnected }
        _ = try await sendAndReceive(ctrlConn, "RNFR \(sourcePath)")
        _ = try await sendAndReceive(ctrlConn, "RNTO \(destPath)")
    }
}

private final class ContinuationState: @unchecked Sendable {
    private let lock = NSLock()
    private var _resumed = false

    func tryMarkResumed() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard !_resumed else { return false }
        _resumed = true
        return true
    }
}

struct FTPPathComponent {
    let name: String
    let isDirectory: Bool
    let size: Int64
}

enum FTPError: Error, LocalizedError {
    case notConnected
    case connectionFailed(String)
    case protocolError(String)

    var errorDescription: String? {
        switch self {
        case .notConnected: return "Not connected to FTP server"
        case .connectionFailed(let msg): return "Connection failed: \(msg)"
        case .protocolError(let msg): return "Protocol error: \(msg)"
        }
    }
}
