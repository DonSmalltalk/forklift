import SwiftUI

struct ConnectPanelView: View {
    @Binding var isPresented: Bool
    @State private var connection = ConnectionItem()
    @State private var selectedColor = Color.blue
    @State private var keyPath: String = ""
    @State private var passphrase: String = ""
    @State private var browseError: String?

    var onConnect: (@Sendable (ConnectionItem, String, String) async -> Void)?
    /// Optional pre-filled connection (e.g. from sidebar click)
    var initialConnection: ConnectionItem?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Connect to Server")
                    .font(.system(size: 14, weight: .semibold))
                Spacer()
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Form
            Form {
                Section {
                    Picker("Protocol", selection: $connection.protocol_) {
                        ForEach(ConnectionProtocol.allCases) { proto in
                            Text(proto.rawValue).tag(proto)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: connection.protocol_) { _, newProto in
                        // Auto-reset port when switching protocols
                        connection.port = newProto.defaultPort
                    }

                    TextField("Server", text: $connection.server)
                        .textFieldStyle(.roundedBorder)
                        .onChange(of: connection.server) { _, _ in
                            if connection.server == "ftp.sjtu.edu.cn" {
                                connection.isAnonymous = true
                                connection.username = "anonymous"
                            }
                        }

                    HStack {
                        TextField("Port", value: $connection.port, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 80)

                        TextField("Username", text: $connection.username)
                            .textFieldStyle(.roundedBorder)
                            .disabled(connection.isAnonymous)
                            .onChange(of: connection.isAnonymous) { _, isAnon in
                                if isAnon { connection.username = "anonymous" }
                            }
                    }

                    Toggle("Connect Anonymously", isOn: $connection.isAnonymous)
                        .onChange(of: connection.isAnonymous) { _, isAnon in
                            if isAnon { connection.username = "anonymous" }
                        }

                    if !connection.useKey && !connection.isAnonymous {
                        SecureField("Password", text: $connection.password)
                            .textFieldStyle(.roundedBorder)
                    }

                    Toggle("Use Private Key", isOn: $connection.useKey)

                    if connection.useKey {
                        HStack {
                            TextField("Key Path", text: $keyPath)
                                .textFieldStyle(.roundedBorder)
                            Button("Browse...") {
                                browseForKey()
                            }
                        }

                        SecureField("Passphrase (optional)", text: $passphrase)
                            .textFieldStyle(.roundedBorder)
                    }
                }

                Section {
                    HStack {
                        Text("Name")
                            .frame(width: 60, alignment: .leading)
                        TextField("Connection Name", text: $connection.name)
                            .textFieldStyle(.roundedBorder)
                    }

                    HStack {
                        Text("Color")
                            .frame(width: 60, alignment: .leading)
                        ForEach(["blue", "red", "green", "orange", "purple"], id: \.self) { color in
                            Circle()
                                .fill(colorForName(color))
                                .frame(width: 20, height: 20)
                                .overlay(
                                    Circle()
                                        .stroke(selectedColor == colorForName(color) ? Color.primary : Color.clear, lineWidth: 2)
                                )
                                .onTapGesture { selectedColor = colorForName(color) }
                        }
                    }
                }

                if let error = browseError {
                    Section {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)

            Divider()

            // Footer
            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Connect") {
                    Task {
                        await performConnect()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(connection.server.isEmpty)
            }
            .padding()
        }
        .frame(width: 420, height: 560)
        .onAppear {
            if let initial = initialConnection {
                connection = initial
                if initial.isAnonymous { selectedColor = colorForName(initial.color) }
            }
        }
    }

    private func performConnect() async {
        await onConnect?(connection, keyPath, passphrase)
        isPresented = false
    }

    private func browseForKey() {
        browseError = nil
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.directoryURL = URL(fileURLWithPath: NSHomeDirectory())
        panel.message = "Select your private key file"

        if panel.runModal() == .OK, let url = panel.url {
            keyPath = url.path
        }
    }

    private func colorForName(_ name: String) -> Color {
        switch name {
        case "blue": return .blue
        case "red": return .red
        case "green": return .green
        case "orange": return .orange
        case "purple": return .purple
        default: return .blue
        }
    }
}
