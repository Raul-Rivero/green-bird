import SwiftUI
import CoastalCore

struct EncyclopediaView: View {
    @Environment(\.contentBundle) private var contentBundle
    @State private var model = EncyclopediaViewModel()

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    categoryChips
                    ForEach(model.visibleSpecies) { species in
                        NavigationLink {
                            SpeciesDetailView(species: species)
                        } label: {
                            speciesRow(species)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Field Guide")
        .onAppear { model.configure(bundle: contentBundle) }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    GlassChip(title: "All", isSelected: model.selectedCategory == nil) {
                        model.selectedCategory = nil
                    }
                    ForEach(model.availableCategories, id: \.self) { cat in
                        GlassChip(title: Theme.displayName(for: cat),
                                  isSelected: model.selectedCategory == cat) {
                            model.selectedCategory = cat
                        }
                    }
                }
            }
        }
    }

    private func speciesRow(_ species: Species) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                ReferencePhoto(name: species.referencePhotoNames.first ?? "", height: 140)
                Text(species.commonName).font(AppFont.body.weight(.semibold))
                Text(species.scientificName).font(AppFont.caption).italic().foregroundStyle(.secondary)
                Text(Theme.displayName(for: species.category))
                    .font(AppFont.caption).foregroundStyle(Theme.oceanTeal)
            }
        }
    }
}
