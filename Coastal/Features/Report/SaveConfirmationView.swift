import SwiftUI

struct SaveConfirmationView: View {
    var onDone: () -> Void

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Theme.conservationGreen)
                    .accessibilityHidden(true)
                Text("Sighting saved").font(AppFont.title)
                Text("Your report is stored on this device and will sync when you're online.")
                    .font(AppFont.body).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Done", action: onDone)
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.conservationGreen)
            }
            .padding(32)
        }
    }
}
