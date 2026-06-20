import SwiftUI
import CoastalCore

struct SignInView: View {
    @Environment(\.authProvider) private var auth
    @State private var model = SignInViewModel()
    var onSignedIn: (AuthSession) -> Void

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("Coastal").font(AppFont.largeTitle)
                Text("Sign in to continue").font(AppFont.body).foregroundStyle(.secondary)
                TextField("Email", text: $model.email)
                    .textContentType(.emailAddress).keyboardType(.emailAddress)
                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                    .textFieldStyle(.roundedBorder)
                SecureField("Password", text: $model.password)
                    .textContentType(.password).textFieldStyle(.roundedBorder)
                if let err = model.errorMessage {
                    Text(err).font(AppFont.caption).foregroundStyle(.red)
                }
                Button {
                    Task { if let s = await model.signIn(using: auth) { onSignedIn(s) } }
                } label: {
                    if model.isSubmitting { ProgressView() }
                    else { Text("Sign in").frame(maxWidth: .infinity) }
                }
                .buttonStyle(.borderedProminent).tint(Theme.oceanTeal)
                .disabled(model.isSubmitting || model.email.isEmpty || model.password.isEmpty)
            }
            .padding(24)
        }
    }
}
