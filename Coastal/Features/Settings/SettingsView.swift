import SwiftUI
import CoastalCore

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.contentBundle) private var contentBundle

    var body: some View {
        NavigationStack {
            List {
                Section("Offline content") {
                    LabeledContent("Species entries", value: "\(contentBundle.species.count)")
                    LabeledContent("Expert protocols", value: "\(contentBundle.protocols.count)")
                }
                Section("About") {
                    LabeledContent("App", value: "Coastal 0.1.0")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
