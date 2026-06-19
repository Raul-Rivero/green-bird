import SwiftUI
import CoastalCore

struct SightingDetailView: View {
    let sighting: Sighting
    @Environment(\.contentBundle) private var contentBundle

    private let photoStore = PhotoStore()

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !sighting.photoFilenames.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(sighting.photoFilenames, id: \.self) { name in
                                    if let ui = photoStore.image(named: name) {
                                        Image(uiImage: ui).resizable().scaledToFill()
                                            .frame(width: 160, height: 160)
                                            .clipShape(RoundedRectangle(cornerRadius: 12))
                                    }
                                }
                            }
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            if let id = sighting.speciesID, let species = contentBundle.species(withID: id) {
                                Text(species.commonName).font(AppFont.title)
                            } else {
                                Text("Unidentified").font(AppFont.title)
                            }
                            Label(Theme.displayName(for: sighting.condition), systemImage: "stethoscope")
                            Text(sighting.timestamp.formatted(date: .abbreviated, time: .shortened))
                                .font(AppFont.caption).foregroundStyle(.secondary)
                            if let lat = sighting.latitude, let lon = sighting.longitude {
                                Label(String(format: "%.4f, %.4f", lat, lon), systemImage: "mappin.and.ellipse")
                                    .font(AppFont.caption).foregroundStyle(Theme.oceanTeal)
                            }
                            if !sighting.notes.isEmpty {
                                Text(sighting.notes).font(AppFont.body)
                            }
                        }
                    }

                    if let id = sighting.shownProtocolID,
                       let proto = contentBundle.protocols.first(where: { $0.id == id }) {
                        Text("Protocol shown").font(AppFont.title)
                        Card { ProtocolDetailView(responseProtocol: proto) }
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Sighting")
        .navigationBarTitleDisplayMode(.inline)
    }
}
