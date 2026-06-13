import Foundation

/// Selects the protocol to present for an identified species + condition.
public struct ProtocolSelector: Sendable {
    private let protocols: [ResponseProtocol]

    public init(protocols: [ResponseProtocol]) {
        self.protocols = protocols
    }

    public func select(speciesID: String, condition: Condition) -> ResponseProtocol? {
        if let exact = protocols.first(where: { $0.speciesID == speciesID && $0.condition == condition }) {
            return exact
        }
        return protocols.first(where: { $0.speciesID == speciesID && $0.condition == .unknown })
    }
}
