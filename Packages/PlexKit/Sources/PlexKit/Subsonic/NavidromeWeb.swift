import Foundation

/// What Navidrome's web page knows and its Subsonic API doesn't: single sign-on, and keys.
///
/// Since 0.66 a plugin can add "Sign in with X" to the login page (OpenID Connect, with the
/// official one). It's made for the browser: it ends on the web page and has no way back to an
/// app. So Orfea makes an API key (0.65) and opens the page that adds a player, with the key
/// already in it: people sign in on the way there and save, and the key starts to work.
public struct NavidromeWeb: Sendable {
    /// How the login page lets people in.
    public struct LoginOptions: Sendable, Equatable {
        /// A "Sign in with X" button.
        public struct Button: Sendable, Equatable, Identifiable, Decodable {
            public let label: String
            public let url: URL
            public var id: URL { url }
        }

        public let buttons: [Button]
        /// The administrator prefers the buttons to names and passwords.
        public let hidesPassword: Bool
    }

    public let baseURL: URL
    let http: HTTPClient

    public init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.http = HTTPClient(session: session)
    }

    // MARK: The login page

    /// The login page's buttons; none on other servers and before 0.66.
    public func loginOptions() async throws -> LoginOptions? {
        // With the slash at the end: without it the server sends somewhere else first.
        let request = HTTPClient.request(baseURL.appending(path: "app/"), headers: ["Accept": "text/html"], timeout: 10)
        return Self.loginOptions(inPage: String(decoding: try await http.data(for: request), as: UTF8.self))
    }

    static func loginOptions(inPage html: String) -> LoginOptions? {
        guard let config = config(inPage: html) else { return nil }
        return LoginOptions(buttons: (config.pluginLogins ?? []).filter { ["http", "https"].contains($0.url.scheme?.lowercased()) },
                            hidesPassword: config.hidePasswordLogin ?? false)
    }

    private struct Config: Decodable {
        let pluginLogins: [LoginOptions.Button]?
        let hidePasswordLogin: Bool?
    }

    /// `window.__APP_CONFIG__ = "…"`: JSON, inside a string that is itself JSON.
    private static func config(inPage html: String) -> Config? {
        guard let match = html.firstMatch(of: /__APP_CONFIG__\s*=\s*("(?:[^"\\]|\\.)*")/),
              let json = try? JSONDecoder().decode(String.self, from: Data(match.1.utf8)) else { return nil }
        return try? JSONDecoder().decode(Config.self, from: Data(json.utf8))
    }

    // MARK: Keys

    /// The web page that adds a player to the user's account, filled in with `key`. Whoever isn't
    /// signed in passes by the login page first, and its buttons lead back here.
    ///
    /// The name is left to them: Navidrome's Save button only works once something is typed.
    ///
    /// All of it comes after the `#`, which browsers keep to themselves: no server or proxy logs the key.
    public func playerForm(key: String) throws -> URL {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let player = String(decoding: try encoder.encode(Player(apiKey: key)), as: UTF8.self)
        guard let source = player.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
              let url = URL(string: baseURL.appending(path: "app/").absoluteString + "#/player/create?source=" + source) else {
            throw URLError(.badURL)
        }
        return url
    }

    struct Player: Encodable {
        let client = "Orfea"
        let apiKey: String
        /// Off when left out, and Last.fm would hear nothing.
        let scrobbleEnabled = true
    }

    /// `nds_` and 22 letters or digits, all as likely: the only form Navidrome takes. The app
    /// makes it, as the web page does; the server keeps no more than its hash.
    public static func newKey() -> String {
        let alphabet = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz")
        var generator = SystemRandomNumberGenerator()
        return "nds_" + String((0..<22).map { _ in alphabet.randomElement(using: &generator)! })
    }
}
