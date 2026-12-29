import AuthenticationServices
import SwiftData
import SwiftUI

@MainActor
final class AuthManager: NSObject, ObservableObject {
    @Published var isSignedIn: Bool = false
    @Published var currentProfile: UserProfile?
    @Published var needsUsernameSetup: Bool = false

    private var modelContext: ModelContext?

    // Held strongly for the duration of a sign-in request. ASAuthorizationController
    // does NOT reliably keep itself alive on iOS 27, so a local-only reference gets
    // deallocated the moment signIn() returns and the sheet never presents (the
    // "Sign in with Apple button is unresponsive" review rejection). Retaining it
    // here keeps the request and its delegate callbacks alive until completion.
    private var activeAuthController: ASAuthorizationController?

    static let shared = AuthManager()

    func configure(context: ModelContext) {
        self.modelContext = context
        checkExistingSession()
    }

    private func checkExistingSession() {
        guard let savedID = UserDefaults.standard.string(forKey: "appleUserID"),
              let context = modelContext
        else { return }

        let descriptor = FetchDescriptor<UserProfile>(
            predicate: #Predicate { $0.appleUserID == savedID }
        )
        if let profile = try? context.fetch(descriptor).first {
            currentProfile = profile
            isSignedIn = true
        }
    }

    // MARK: - Sign In

    func signIn() {
        let provider = ASAuthorizationAppleIDProvider()
        let request = provider.createRequest()
        request.requestedScopes = [.fullName, .email]

        let controller = ASAuthorizationController(authorizationRequests: [request])
        controller.delegate = self
        controller.presentationContextProvider = self
        // Retain until the delegate fires (see activeAuthController note above).
        activeAuthController = controller
        controller.performRequests()
    }

    func handleSignIn(result: Result<ASAuthorization, Error>) {
        switch result {
        case .failure(let error):
            print("Sign in with Apple failed: \(error)")
        case .success(let auth):
            guard let cred = auth.credential as? ASAuthorizationAppleIDCredential,
                  let context = modelContext
            else { return }

            let userID = cred.user
            let name = [cred.fullName?.givenName, cred.fullName?.familyName]
                .compactMap { $0 }.joined(separator: " ")
            let displayName = name.isEmpty ? "FlockAlert User" : name
            let email = cred.email

            let descriptor = FetchDescriptor<UserProfile>(
                predicate: #Predicate { $0.appleUserID == userID }
            )
            if let existing = try? context.fetch(descriptor).first {
                currentProfile = existing
            } else {
                let pending = UserDefaults.standard.string(forKey: "pendingUsername")
                let finalName = (pending?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? displayName
                UserDefaults.standard.removeObject(forKey: "pendingUsername")
                let profile = UserProfile(appleUserID: userID, displayName: finalName, email: email)
                context.insert(profile)
                try? context.save()
                currentProfile = profile
                needsUsernameSetup = true
            }

            UserDefaults.standard.set(userID, forKey: "appleUserID")
            isSignedIn = true

            // Link RevenueCat customer to Apple user ID
            Task { await SubscriptionManager.shared.loginRevenueCat(appleUserID: userID) }
        }
    }

    func continueAsGuest(context: ModelContext) {
        let guestID = "guest_\(UUID().uuidString)"
        let pending = UserDefaults.standard.string(forKey: "pendingUsername")
        let name = (pending?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 } ?? "Anonymous Scout"
        UserDefaults.standard.removeObject(forKey: "pendingUsername")
        let profile = UserProfile(appleUserID: guestID, displayName: name, isGuest: true)
        context.insert(profile)
        try? context.save()
        currentProfile = profile
        UserDefaults.standard.set(guestID, forKey: "appleUserID")
        isSignedIn = true
        needsUsernameSetup = true
    }

    func updateDisplayName(_ name: String, context: ModelContext) {
        guard let profile = currentProfile else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        profile.displayName = trimmed
        try? context.save()
        objectWillChange.send()
    }

    func signOut() {
        UserDefaults.standard.removeObject(forKey: "appleUserID")
        currentProfile = nil
        isSignedIn = false
    }

    func deleteAccount(context: ModelContext) {
        if let profile = currentProfile {
            context.delete(profile)
            try? context.save()
        }
        UserDefaults.standard.removeObject(forKey: "appleUserID")
        currentProfile = nil
        isSignedIn = false
    }

    func awardPoints(_ amount: Int, context: ModelContext) {
        guard let profile = currentProfile else { return }
        profile.points += amount
        try? context.save()
    }

    func recordReport(context: ModelContext) {
        guard let profile = currentProfile else { return }
        profile.camerasReported += 1
        profile.points += 10
        try? context.save()
    }

    func recordVerification(photoData: Data?, context: ModelContext) {
        guard let profile = currentProfile else { return }
        let pts = photoData != nil ? 25 : 10
        profile.photosUploaded += 1
        profile.points += pts
        try? context.save()
    }
}

// MARK: - ASAuthorizationControllerDelegate

extension AuthManager: ASAuthorizationControllerDelegate {
    nonisolated func authorizationController(controller: ASAuthorizationController,
                                             didCompleteWithAuthorization authorization: ASAuthorization) {
        Task { @MainActor in
            self.activeAuthController = nil
            self.handleSignIn(result: .success(authorization))
        }
    }

    nonisolated func authorizationController(controller: ASAuthorizationController,
                                             didCompleteWithError error: Error) {
        print("Sign in with Apple error: \(error)")
        Task { @MainActor in
            self.activeAuthController = nil
        }
    }
}

// MARK: - ASAuthorizationControllerPresentationContextProviding

extension AuthManager: ASAuthorizationControllerPresentationContextProviding {
    nonisolated func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        // ASAuthorizationController may call this on the main thread in iOS 26+.
        // DispatchQueue.main.sync from the main thread causes a deadlock, so we
        // check Thread.isMainThread and only sync-dispatch when we're off it.
        let findAnchor = { () -> ASPresentationAnchor in
            let windowScenes = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                // Prefer the foreground-active scene (matters on iPad, where several
                // scenes can be connected at once and only one is actually on screen).
                .sorted { a, b in a.activationState.rawValue < b.activationState.rawValue }
            let windows = windowScenes.flatMap { $0.windows }
            // Never hand back a brand-new detached UIWindow(): the sign-in sheet has
            // nothing real to present on, so the button looks "unresponsive" (the
            // exact review rejection). Fall through to any visible window instead.
            if let keyWindow = windows.first(where: { $0.isKeyWindow }) {
                return keyWindow
            }
            if let visibleWindow = windows.first(where: { !$0.isHidden }) {
                return visibleWindow
            }
            if let anyWindow = windows.first {
                return anyWindow
            }
            // Last resort: attach a window to a real active scene so it can present.
            if let scene = windowScenes.first {
                let w = UIWindow(windowScene: scene)
                w.makeKeyAndVisible()
                return w
            }
            return UIWindow()
        }
        if Thread.isMainThread {
            return findAnchor()
        } else {
            return DispatchQueue.main.sync { findAnchor() }
        }
    }
}
