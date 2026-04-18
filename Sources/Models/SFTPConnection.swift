import Foundation
import Citadel
import Crypto
import NIOCore

/// Manages a single SFTP connection lifecycle.
actor SFTPConnection {
    let id = UUID()
    let server: String
    let port: Int
    let username: String

    private var client: SSHClient?
    private var sftp: SFTPClient?

    var isConnected: Bool { sftp != nil }

    init(server: String, port: Int, username: String) {
        self.server = server
        self.port = port
        self.username = username
    }

    func connect(password: String) async throws {
        let settings = SSHClientSettings(
            host: server,
            port: port,
            authenticationMethod: { .passwordBased(username: self.username, password: password) },
            hostKeyValidator: .acceptAnything()
        )
        let connectedClient = try await SSHClient.connect(to: settings)
        // If openSFTP fails, reset client so isConnected reflects the true state
        do {
            sftp = try await connectedClient.openSFTP()
            client = connectedClient
        } catch {
            client = nil
            throw SFTPError.connectionFailed(error.localizedDescription)
        }
    }

    func connect(keyPath: String, passphrase: String) async throws {
        // Note: Key-based auth via external private key loading requires access to
        // Citadel-internal key types. For now, key-based auth is not supported.
        // Users should use password authentication instead.
        print("[SFTPConnection] Key-based auth not implemented. Please use password authentication.")
        throw SFTPError.unsupportedKeyFormat
    }

    func listDirectory(at path: String) async throws -> [SFTPPathComponent] {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        let listing = try await sftp.listDirectory(atPath: path)
        return listing.flatMap { $0.components }
    }

    func getRealPath(at path: String) async throws -> String {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        return try await sftp.getRealPath(atPath: path)
    }

    func deleteItem(at path: String, isDirectory: Bool) async throws {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        if isDirectory {
            try await sftp.rmdir(at: path)
        } else {
            try await sftp.remove(at: path)
        }
    }

    func createFolder(at path: String) async throws {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        try await sftp.createDirectory(atPath: path)
    }

    func downloadFile(remotePath: String, localPath: String) async throws {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        let buffer = try await sftp.withFile(filePath: remotePath, flags: .read) { file in
            try await file.readAll()
        }
        guard let data = buffer.getData(at: 0, length: buffer.readableBytes), !data.isEmpty else {
            throw SFTPError.downloadFailed("Could not read file data from server")
        }
        try data.write(to: URL(fileURLWithPath: localPath))
    }

    func uploadFile(localPath: String, remotePath: String) async throws {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        let fileData = try Data(contentsOf: URL(fileURLWithPath: localPath))
        let buffer = ByteBuffer(data: fileData)
        _ = try await sftp.withFile(filePath: remotePath, flags: [.write, .forceCreate]) { file in
            try await file.write(buffer)
        }
    }

    func copyItem(from sourcePath: String, to destPath: String, isDirectory: Bool) async throws {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        if isDirectory {
            throw SFTPError.connectionFailed("Directory copy not supported")
        }
        let buffer = try await sftp.withFile(filePath: sourcePath, flags: .read) { file in
            try await file.readAll()
        }
        guard let data = buffer.getData(at: 0, length: buffer.readableBytes), !data.isEmpty else {
            throw SFTPError.downloadFailed("Could not read file data from server")
        }
        let writeBuf = ByteBuffer(data: data)
        _ = try await sftp.withFile(filePath: destPath, flags: [.write, .forceCreate]) { file in
            try await file.write(writeBuf)
        }
    }

    func moveItem(from sourcePath: String, to destPath: String, isDirectory: Bool) async throws {
        guard let sftp = sftp else { throw SFTPError.notConnected }
        try await sftp.rename(at: sourcePath, to: destPath)
    }

    func disconnect() async {
        try? await sftp?.close()
        sftp = nil
        client = nil
    }
}

enum SFTPError: Error, LocalizedError {
    case notConnected
    case connectionFailed(String)
    case unsupportedKeyFormat
    case authenticationFailed
    case downloadFailed(String)

    var errorDescription: String? {
        switch self {
        case .notConnected: return "Not connected to server"
        case .connectionFailed(let msg): return "Connection failed: \(msg)"
        case .unsupportedKeyFormat: return "Unsupported private key format"
        case .authenticationFailed: return "Authentication failed"
        case .downloadFailed(let msg): return "Download failed: \(msg)"
        }
    }
}

extension SFTPPathComponent {
    func toFileItem(parentPath: String) -> FileItem {
        let fullPath: String
        if parentPath.hasSuffix("/") {
            fullPath = "\(parentPath)\(filename)"
        } else {
            fullPath = "\(parentPath)/\(filename)"
        }
        let isDir = isDirectory
        let size = Int64(attributes.size ?? 0)
        let modDate = attributes.accessModificationTime?.modificationTime ?? Date()

        return FileItem(
            name: filename,
            path: fullPath,
            isDirectory: isDir,
            size: size,
            modifiedDate: modDate,
            iconName: iconName
        )
    }

    var isDirectory: Bool {
        guard let p = attributes.permissions else { return false }
        return (p & 0o170000) == 0o040000
    }

    var iconName: String {
        if isDirectory { return "folder" }
        let ext = URL(fileURLWithPath: filename).pathExtension.lowercased()
        switch ext {
        case "pdf": return "doc.richtext"
        case "zip", "tar", "gz", "rar", "7z": return "doc.zipper"
        case "txt", "md", "rtf", "doc", "docx": return "doc.text"
        case "jpg", "jpeg", "png", "gif", "webp", "tiff", "bmp", "heic": return "photo"
        case "mp3", "wav", "m4a", "flac", "aac", "ogg": return "music.note"
        case "mp4", "mov", "avi", "mkv", "wmv", "m4v": return "film"
        case "swift", "py", "js", "ts", "rb", "go", "rs", "java", "c", "cpp", "h": return "chevron.left.forwardslash.chevron.right"
        case "svg": return "photo"
        default: return "doc"
        }
    }
}
