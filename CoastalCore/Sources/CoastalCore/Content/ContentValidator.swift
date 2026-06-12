import Foundation

/// A single content problem found during validation.
public enum ContentIssue: Error, Equatable {
    case speciesHasNoProtocol(String)
    case protocolReferencesUnknownSpecies(protocolID: String, speciesID: String)
    case protocolHasNoContact(String)
    case speciesReferencesUnknownProtocol(speciesID: String, protocolID: String)
}

/// Validates referential integrity and safety rules of bundled content.
public enum ContentValidator {
    public static func validate(_ bundle: ContentBundle) -> [ContentIssue] {
        var issues: [ContentIssue] = []
        let speciesIDs = Set(bundle.species.map(\.id))
        let protocolIDs = Set(bundle.protocols.map(\.id))
        let speciesIDsWithProtocol = Set(bundle.protocols.map(\.speciesID))

        for species in bundle.species {
            if !speciesIDsWithProtocol.contains(species.id) {
                issues.append(.speciesHasNoProtocol(species.id))
            }
            for pid in species.protocolIDs where !protocolIDs.contains(pid) {
                issues.append(.speciesReferencesUnknownProtocol(speciesID: species.id, protocolID: pid))
            }
        }

        for proto in bundle.protocols {
            if !speciesIDs.contains(proto.speciesID) {
                issues.append(.protocolReferencesUnknownSpecies(protocolID: proto.id, speciesID: proto.speciesID))
            }
            if proto.contactPhone.trimmingCharacters(in: .whitespaces).isEmpty {
                issues.append(.protocolHasNoContact(proto.id))
            }
        }

        return issues
    }
}
