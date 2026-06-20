import Foundation
import CoastalCore

@MainActor @Observable final class SignInViewModel {
    var email = ""
    var password = ""
    var errorMessage: String?
    var isSubmitting = false

    func signIn(using auth: AuthProvider) async -> AuthSession? {
        isSubmitting = true; errorMessage = nil
        defer { isSubmitting = false }
        do { return try await auth.signIn(email: email, password: password) }
        catch { errorMessage = "Sign-in failed. Check your email and password."; return nil }
    }
}
