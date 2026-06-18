import Foundation
import Observation
import CoastalCore

@MainActor @Observable
final class EncyclopediaViewModel {
    private(set) var allSpecies: [Species] = []
    /// `nil` means "All".
    var selectedCategory: SpeciesCategory?

    func configure(bundle: ContentBundle) {
        allSpecies = bundle.species
    }

    var visibleSpecies: [Species] {
        let list = selectedCategory.map { cat in allSpecies.filter { $0.category == cat } } ?? allSpecies
        return list.sorted { $0.commonName < $1.commonName }
    }

    /// Categories that actually have entries, with Coral featured first.
    var availableCategories: [SpeciesCategory] {
        let present = Set(allSpecies.map(\.category))
        return SpeciesCategory.allCases
            .filter { present.contains($0) }
            .sorted { lhs, rhs in
                if lhs == .coral { return true }
                if rhs == .coral { return false }
                return Theme.displayName(for: lhs) < Theme.displayName(for: rhs)
            }
    }
}
