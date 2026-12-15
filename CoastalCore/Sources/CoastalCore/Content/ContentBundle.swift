import Foundation

/// Holds the bundled reference content and provides lookups.
public struct ContentBundle: Sendable, Equatable {
    public let species: [Species]
    public let protocols: [ResponseProtocol]

    public init(species: [Species], protocols: [ResponseProtocol]) {
        self.species = species
        self.protocols = protocols
    }

    /// Loads `species.json` and `protocols.json` from the package resources.
    public static func loadBundled() throws -> ContentBundle {
        let species: [Species] = try decodeResource("species")
        let protocols: [ResponseProtocol] = try decodeResource("protocols")
        return ContentBundle(species: species, protocols: protocols)
    }

    public func species(withID id: String) -> Species? {
        species.first { $0.id == id }
    }

    public func species(inCategory category: SpeciesCategory) -> [Species] {
        species.filter { $0.category == category }
    }

    public func protocols(forSpeciesID id: String) -> [ResponseProtocol] {
        protocols.filter { $0.speciesID == id }
    }

    private static func decodeResource<T: Decodable>(_ name: String) throws -> T {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
            throw ContentError.resourceMissing(name)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(T.self, from: data)
    }
}

public enum ContentError: Error, Equatable {
    case resourceMissing(String)
}
