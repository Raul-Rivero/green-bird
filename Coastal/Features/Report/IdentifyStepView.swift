import SwiftUI
import CoastalCore

struct IdentifyStepView: View {
    @Bindable var model: ReportFlowViewModel
    /// Hand-off to the Assistant tab.
    var onAskAssistant: () -> Void

    @State private var category: SpeciesCategory?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(title: "All", isSelected: category == nil) { category = nil }
                    ForEach(presentCategories, id: \.self) { cat in
                        chip(title: Theme.displayName(for: cat), isSelected: category == cat) {
                            category = cat
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 8)

            List {
                Section {
                    Button(action: onAskAssistant) {
                        Label("Not sure? Ask the Assistant", systemImage: "bubble.left.and.bubble.right.fill")
                            .foregroundStyle(Theme.oceanTeal)
                    }
                }
                ForEach(model.species(inCategory: category)) { species in
                    Button {
                        model.selectedSpeciesID = species.id
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(species.commonName).foregroundStyle(.primary)
                                Text(species.scientificName).font(AppFont.caption).italic()
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if model.selectedSpeciesID == species.id {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Theme.conservationGreen)
                            }
                        }
                    }
                }
            }
        }
    }

    private var presentCategories: [SpeciesCategory] {
        let present = Set(model.species.map(\.category))
        return SpeciesCategory.allCases.filter { present.contains($0) }
    }

    private func chip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(AppFont.caption.weight(.semibold))
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(isSelected ? Theme.oceanTeal : Color(.systemBackground), in: Capsule())
                .foregroundStyle(isSelected ? .white : Color.primary)
        }
    }
}
