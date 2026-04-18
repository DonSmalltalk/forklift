import Foundation
import Network

// Simple FTP connection test for anonymous login to 192.168.100.167

func testFTPAnonymousLogin() async throws {
    let server = "ftp.sunet.se"
    let port: UInt16 = 21

    let host = NWEndpoint.Host(server)
    let portVal = NWEndpoint.Port(integerLiteral: port)
    let conn = NWConnection(host: host, port: portVal, using: .tcp)

    print("Connecting to \(server):\(port)...")

    // Wait for connection
    for i in 0..<100 {
        switch conn.state {
        case .ready:
            print("✓ Connected!")
            break
        case .failed(let err):
            print("✗ Connection failed: \(err)")
            return
        case .cancelled:
            print("✗ Connection cancelled")
            return
        default:
            if i == 99 {
                print("✗ Connection timed out")
                conn.cancel()
                return
            }
        }
        try await Task.sleep(nanoseconds: 50_000_000) // 50ms
    }

    // Read welcome message
    let welcome = try await readResponse(conn)
    print("Server welcome: \(welcome.trimmingCharacters(in: .whitespacesAndNewlines))")

    // Send USER command for anonymous
    print("\nSending: USER anonymous")
    try await sendCommand(conn, "USER anonymous")
    let userResponse = try await readResponse(conn)
    print("Server response: \(userResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

    // Send PASS command (any email format)
    print("\nSending: PASS anonymous@test.com")
    try await sendCommand(conn, "PASS anonymous@test.com")
    let passResponse = try await readResponse(conn)
    print("Server response: \(passResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

    // Send PWD command
    print("\nSending: PWD")
    try await sendCommand(conn, "PWD")
    let pwdResponse = try await readResponse(conn)
    print("Server response: \(pwdResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

    // Send LIST command (using PASV)
    print("\nSending: PASV")
    try await sendCommand(conn, "PASV")
    let pasvResponse = try await readResponse(conn)
    print("Server response: \(pasvResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

    // Parse PASV response
    if let (_, dataPort) = parsePASV(pasvResponse) {
        print("Data connection host: \(server), port: \(dataPort)")
    } else {
        print("Failed to parse PASV response")
    }

    // Quit
    print("\nSending: QUIT")
    try await sendCommand(conn, "QUIT")
    let quitResponse = try await readResponse(conn)
    print("Server response: \(quitResponse.trimmingCharacters(in: .whitespacesAndNewlines))")

    conn.cancel()
    print("\n✓ Test completed successfully!")
}

func sendCommand(_ conn: NWConnection, _ command: String) async throws {
    let data = (command + "\r\n").data(using: .utf8)!
    conn.send(content: data, completion: .contentProcessed { error in
        if let e = error { print("Send error: \(e)") }
    })
    try await Task.sleep(nanoseconds: 100_000_000) // 100ms
}

func readResponse(_ conn: NWConnection) async throws -> String {
    return try await withCheckedThrowingContinuation { continuation in
        conn.receive(minimumIncompleteLength: 1, maximumLength: 8192) { data, _, _, error in
            if let error = error {
                continuation.resume(throwing: error)
            } else if let d = data, let str = String(data: d, encoding: .utf8) {
                continuation.resume(returning: str)
            } else {
                continuation.resume(returning: "")
            }
        }
    }
}

func parsePASV(_ response: String) -> (String, UInt16)? {
    let pattern = #"(\d+),(\d+),(\d+),(\d+),(\d+),(\d+)"#
    guard let regex = try? NSRegularExpression(pattern: pattern),
          let match = regex.firstMatch(in: response, range: NSRange(response.startIndex..., in: response)) else {
        return nil
    }
    let h1 = response[Range(match.range(at: 1), in: response)!]
    let h2 = response[Range(match.range(at: 2), in: response)!]
    let h3 = response[Range(match.range(at: 3), in: response)!]
    let h4 = response[Range(match.range(at: 4), in: response)!]
    let p1 = Int(response[Range(match.range(at: 5), in: response)!])!
    let p2 = Int(response[Range(match.range(at: 6), in: response)!])!
    return ("\(h1).\(h2).\(h3).\(h4)", UInt16(p1 * 256 + p2))
}

Task {
    do {
        try await testFTPAnonymousLogin()
    } catch {
        print("Error: \(error)")
    }
}

// Keep the process running
RunLoop.main.run()
