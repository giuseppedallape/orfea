import AuthenticationServices
import PlexKit

/// Navidrome's single sign-on, in the browser's own window: passkeys work there, as they don't
/// in an app's web view, and so do the providers that refuse those (Google).
///
/// Navidrome can't send anyone back to an app. So the window opens where players are added, with
/// Orfea's key filled in, and closes by itself once the server takes that key.
final class NavidromeSignOn: NSObject, ASWebAuthenticationPresentationContextProviding {
    /// Navidrome refuses a key without looking after 5 failures in 20 seconds.
    private static let interval = Duration.seconds(5)

    /// Throws `CancellationError` if they close the window without saving the player.
    func credentials(at url: URL) async throws -> SubsonicClient.Credentials {
        let key = NavidromeWeb.newKey()
        let page = try NavidromeWeb(baseURL: url).playerForm(key: key)

        let (closed, hasClosed) = AsyncStream.makeStream(of: (any Error)?.self)
        // The scheme is never called: a session must have one.
        let session = ASWebAuthenticationSession(url: page, callback: .customScheme("dev.orfea.signon")) { @Sendable _, error in
            hasClosed.yield(error)
            hasClosed.finish()
        }
        session.presentationContextProvider = self
        // Neither the key nor the sign-in stays in the browser.
        session.prefersEphemeralWebBrowserSession = true
        guard session.start() else { throw URLError(.cannotLoadFromNetwork) }
        defer { session.cancel() }

        let saved = Task {
            while true {
                try await Task.sleep(for: Self.interval)
                // Refused until the player is saved. Without a network, it tries again too.
                if let credentials = try? await SubsonicClient.credentials(apiKey: key, at: url) {
                    hasClosed.finish()
                    return credentials
                }
            }
        }
        defer { saved.cancel() }

        var failure: (any Error)?
        for await error in closed { failure = error }
        if failure == nil, !Task.isCancelled { return try await saved.value }
        // They may have saved and closed it before Orfea asked.
        if let credentials = try? await SubsonicClient.credentials(apiKey: key, at: url) { return credentials }
        if let failure, (failure as? ASWebAuthenticationSessionError)?.code != .canceledLogin { throw failure }
        throw CancellationError()
    }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        #if os(iOS)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
            preconditionFailure("Someone tapped a button, so there is a window.")
        }
        return scene.keyWindow ?? ASPresentationAnchor(windowScene: scene)
        #else
        return NSApp.keyWindow ?? ASPresentationAnchor()
        #endif
    }
}
