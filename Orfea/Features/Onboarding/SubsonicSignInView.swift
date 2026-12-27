import SwiftUI
import PlexKit

/// Connects to Navidrome (or any Subsonic server): an address, then a name and password, an
/// API key, or the single sign-on the server offers.
/// The password is turned into a salted token straight away and never stored.
struct SubsonicSignInView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    /// The last address that answered, offered again next time.
    @AppStorage("subsonic.lastAddress") private var address = ""
    @AppStorage("subsonic.lastUser") private var user = ""
    @State private var password = ""
    @State private var key = ""
    @State private var method = Method.password
    /// What the login page at this address offers besides (Navidrome 0.66, with a plugin).
    @State private var options: NavidromeWeb.LoginOptions?
    @State private var signOn = NavidromeSignOn()
    @State private var working = false
    @State private var error: String?
    @FocusState private var focus: Field?

    private enum Field { case address, user, password, key }
    private enum Method { case password, key }

    var body: some View {
        NavigationStack {
            Form {
                // First, or the keyboard covers it.
                if let error {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                    }
                }

                Section {
                    TextField("https://music.example.com", text: $address)
                        .textContentType(.URL)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        #endif
                        .focused($focus, equals: .address)
                        .onSubmit { focus = method == .key ? .key : .user }
                } header: {
                    Text("Server Address")
                } footer: {
                    Text("Navidrome, or any server that speaks Subsonic.")
                }

                if let options, !options.buttons.isEmpty {
                    Section {
                        ForEach(options.buttons) { button in
                            Button(button.label) {
                                focus = nil
                                Task { await signOnTheWeb() }
                            }
                        }
                    } header: {
                        Text("Single Sign-On")
                    } footer: {
                        Text("Sign in on Navidrome's page, then give the new player a name and save it. That gives Orfea an API key of its own, which you can revoke there.")
                    }
                }

                Section {
                    Picker("Sign in with", selection: $method) {
                        Text("Password").tag(Method.password)
                        Text("API Key").tag(Method.key)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    if method == .password {
                        TextField("Name", text: $user)
                            .textContentType(.username)
                            .autocorrectionDisabled()
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            #endif
                            .focused($focus, equals: .user)
                            .onSubmit { focus = .password }
                        SecureField("Password", text: $password)
                            .textContentType(.password)
                            .focused($focus, equals: .password)
                            .onSubmit { Task { await signIn() } }
                    } else {
                        SecureField("API Key", text: $key)
                            .autocorrectionDisabled()
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            #endif
                            .focused($focus, equals: .key)
                            .onSubmit { Task { await signIn() } }
                    }
                } footer: {
                    if method == .password {
                        Text("Orfea keeps a token made from your password, never the password itself.")
                    } else {
                        Text("Make one in Navidrome, under Players. It takes version 0.65 or later.")
                    }
                }

                Section {
                    Button {
                        Task { await signIn() }
                    } label: {
                        HStack {
                            Text("Sign In")
                            if working { Spacer(); ProgressView() }
                        }
                    }
                    .disabled(address.isEmpty || (method == .key ? key.isEmpty : user.isEmpty || password.isEmpty))
                }
            }
            .navigationTitle("Navidrome")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
            }
            .disabled(working)
            .task(id: address) { await lookForSignOn() }
            .onAppear { focus = address.isEmpty ? .address : (user.isEmpty ? .user : .password) }
        }
    }

    /// The address as typed, with what people leave out.
    private var url: URL? {
        var text = address.trimmingCharacters(in: .whitespaces)
        if !text.contains("://") { text = "https://" + text }
        while text.hasSuffix("/") { text.removeLast() }
        guard let url = URL(string: text), url.host() != nil else { return nil }
        return url
    }

    /// Asks the login page what it offers, once the address stops changing.
    private func lookForSignOn() async {
        options = nil
        guard let url, let host = url.host(), host.contains(".") || host == "localhost" || url.port != nil,
              (try? await Task.sleep(for: .milliseconds(700))) != nil else { return }
        let found = try? await NavidromeWeb(baseURL: url).loginOptions()
        guard !Task.isCancelled else { return }
        withAnimation { options = found }
    }

    private func signIn() async {
        let password = password, key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let user = user.trimmingCharacters(in: .whitespaces)
        let refusal = method == .key ? String(localized: "This key isn't valid. It may have been revoked.")
            : String(localized: "Wrong name or password.")
        await connect(refusal: refusal) { url in
            if method == .key { return try await SubsonicClient.credentials(apiKey: key, at: url) }
            self.password = ""
            return SubsonicClient.Credentials(user: user, password: password)
        }
    }

    /// Navidrome's own page adds Orfea as a player, with a key made here.
    private func signOnTheWeb() async {
        await connect(refusal: String(localized: "Navidrome couldn't sign you in. Try again.")) { url in
            try await signOn.credentials(at: url)
        }
    }

    private func connect(refusal: String, _ credentials: (URL) async throws -> SubsonicClient.Credentials) async {
        guard let url else {
            error = String(localized: "That doesn't look like an address.")
            return
        }
        withAnimation { error = nil }
        working = true
        defer { working = false }
        do {
            let credentials = try await credentials(url)
            let response = try await SubsonicClient(baseURL: url, credentials: credentials).ping()
            address = url.absoluteString
            user = credentials.user
            key = ""
            error = nil
            let name = response.type.map { $0.prefix(1).uppercased() + $0.dropFirst() } ?? url.host() ?? "Subsonic"
            dismiss()
            await app.openSubsonic(.init(url: url, serverName: name, credentials: credentials))
        } catch is CancellationError {
            // Closed the web page: they know.
        } catch PlexError.unauthorized {
            error = refusal
        } catch SubsonicError.keysNotSupported {
            error = SubsonicError.keysNotSupported.localizedDescription
        } catch let urlError as URLError {
            error = urlError.localizedDescription
        } catch {
            // A web page, a 404, JSON that isn't Subsonic's…
            self.error = String(localized: "No Subsonic server answers at this address.")
        }
    }
}
