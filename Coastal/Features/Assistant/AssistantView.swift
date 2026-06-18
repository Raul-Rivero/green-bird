import SwiftUI
import CoastalCore

/// Visual-only identification helper this iteration. It points to encyclopedia
/// entries and expert protocols; it never invents care advice. A real assistant
/// is a later phase.
struct AssistantView: View {
    @Environment(\.contentBundle) private var contentBundle

    private let scripted: [(question: String, answer: String)] = [
        ("How do I identify what I found?",
         "Open the Field Guide and filter by category. Compare the key traits listed on each entry to what you're seeing."),
        ("The animal looks hurt — what do I do?",
         "Start a report. After you pick the species and its condition, you'll see the expert-authored protocol with do's, don'ts, and a tap-to-call contact."),
        ("Can you tell me how to treat an injured animal?",
         "No — care guidance is expert-authored only and comes from the response protocols. Never attempt treatment yourself; call the contact listed in the protocol.")
    ]

    var body: some View {
        ZStack {
            Theme.sand.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Identification helper", systemImage: "bubble.left.and.bubble.right.fill")
                                .font(AppFont.title).foregroundStyle(Theme.oceanTeal)
                            Text("I can point you to the right field-guide entry and expert protocol. I never invent care advice.")
                                .font(AppFont.body).foregroundStyle(.secondary)
                        }
                    }

                    ForEach(scripted, id: \.question) { item in
                        Card {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(item.question).font(AppFont.body.weight(.semibold))
                                Text(item.answer).font(AppFont.body).foregroundStyle(.secondary)
                            }
                        }
                    }

                    Text("Browse the guide").font(AppFont.title)
                    ForEach(contentBundle.species) { species in
                        NavigationLink(value: species) {
                            Card {
                                HStack {
                                    Text(species.commonName).foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Assistant")
        .navigationDestination(for: Species.self) { species in
            SpeciesDetailView(species: species)
        }
    }
}
