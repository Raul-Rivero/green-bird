import SwiftUI
import CoastalCore

struct SpeciesDetailView: View {
    let species: Species
    @Environment(\.contentBundle) private var contentBundle

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ReferencePhoto(name: species.referencePhotoNames.first ?? "", height: 220)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(species.commonName).font(AppFont.largeTitle)
                        Text(species.scientificName).font(AppFont.body).italic().foregroundStyle(.secondary)
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Key traits").font(AppFont.body.weight(.semibold))
                            ForEach(species.traits, id: \.self) { trait in
                                Label(trait, systemImage: "eye.fill")
                                    .font(AppFont.body).foregroundStyle(Theme.oceanTeal)
                            }
                        }
                    }

                    let protocols = contentBundle.protocols(forSpeciesID: species.id)
                    if !protocols.isEmpty {
                        Text("Response protocols").font(AppFont.title)
                        ForEach(protocols) { proto in
                            Card {
                                VStack(alignment: .leading, spacing: 8) {
                                    HStack {
                                        Text("If \(Theme.displayName(for: proto.condition))")
                                            .font(AppFont.body.weight(.semibold))
                                        Spacer()
                                        UrgencyBadge(urgency: proto.urgency)
                                    }
                                    ProtocolDetailView(responseProtocol: proto)
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle(species.commonName)
        .navigationBarTitleDisplayMode(.inline)
    }
}
