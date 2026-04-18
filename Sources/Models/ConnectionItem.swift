import Foundation

enum ConnectionProtocol: String, CaseIterable, Identifiable {
    case sftp = "SFTP"
    case ftp = "FTP"
    case ftpTLS = "FTP TLS"
    case smb = "SMB"
    case afp = "AFP"

    var id: String { rawValue }

    var defaultPort: Int {
        switch self {
        case .sftp: return 22
        case .ftp: return 21
        case .ftpTLS: return 21
        case .smb: return 445
        case .afp: return 548
        }
    }
}

struct ConnectionItem: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var protocol_: ConnectionProtocol
    var server: String
    var port: Int
    var username: String
    var password: String
    var useKey: Bool
    var keyPath: String?
    var color: String
    var savePassword: Bool
    var isAnonymous: Bool

    var displayName: String {
        name.isEmpty ? "\(server)" : name
    }

    var connectionString: String {
        let user = isAnonymous ? "anonymous" : username
        return "\(protocol_.rawValue.lowercased())://\(user)@\(server):\(port)"
    }

    init(
        name: String = "",
        protocol_: ConnectionProtocol = .sftp,
        server: String = "",
        port: Int? = nil,
        username: String = "",
        password: String = "",
        useKey: Bool = false,
        keyPath: String? = nil,
        color: String = "blue",
        savePassword: Bool = false,
        isAnonymous: Bool = false
    ) {
        self.name = name
        self.protocol_ = protocol_
        self.server = server
        self.port = port ?? protocol_.defaultPort
        self.username = username
        self.password = password
        self.useKey = useKey
        self.keyPath = keyPath
        self.color = color
        self.savePassword = savePassword
        self.isAnonymous = isAnonymous
    }
}
