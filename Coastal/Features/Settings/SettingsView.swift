import SwiftUI
import SwiftData
import CoastalCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.contentBundle) private var contentBundle
    @Environment(\.sightingUploader) private var sightingUploader
    @Environment(\.modelContext) private var context
    @Environment(\.authProvider) private var auth
    @Environment(\.currentUserID) private var userID
    @Environment(\.onSignOut) private var onSignOut

    @State private var model = SettingsViewModel()

    var body: some View {
        NavigationStack {
            List {
                if let profile = model.profile {
                    Section("Reporter") {
                        LabeledContent("Name", value: profile.displayName)
                        LabeledContent("Email", value: profile.email)
                        LabeledContent("Organization", value: profile.organizationName)
                    }
                }

                Section("Sync") {
                    LabeledContent("Pending reports", value: "\(model.pendingCount)")
                    Button {
                        Task {
                            await model.sync(context: context, uploader: sightingUploader, userID: userID)
                        }
                    } label: {
                        if model.isSyncing {
                            ProgressView()
                        } else {
                            Label("Sync now", systemImage: "arrow.triangle.2.circlepath")
                        }
                    }
                    .disabled(model.pendingCount == 0 || model.isSyncing)
                }

                Section("Offline content") {
                    LabeledContent("Species entries", value: "\(contentBundle.species.count)")
                    LabeledContent("Response protocols", value: "\(contentBundle.protocols.count)")
                }

                Section {
                    LabeledContent("App", value: "Coastal 0.1.0")
                    NavigationLink("Photo credits") { PhotoCreditsView() }
                } header: {
                    Text("About")
                } footer: {
                    Text("Guidance is summarized from official sources and has not been reviewed by a marine expert. Coastal is not affiliated with any agency.")
                }

                Section {
                    Button(role: .destructive) {
                        Task { await model.signOut(using: auth, onSignOut: onSignOut) }
                    } label: { Text("Sign out") }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear { model.load(context: context, userID: userID) }
            .onReceive(NotificationCenter.default.publisher(for: .sightingsDidSync)) { _ in
                model.refreshPendingCount(context: context, userID: userID)
            }
        }
    }
}
