import Foundation

/// A ranked identification guess from the (future) Core ML model.
public struct SpeciesCandidate: Codable, Equatable, Sendable {
    /// Matches `Species.id`.
    public let speciesID: String
    /// 0...1 model confidence.
    public let confidence: Double

    public init(speciesID: String, confidence: Double) {
        self.speciesID = speciesID
        self.confidence = confidence
    }
}

/// Phase-2 Core ML seam: photo -> ranked species candidates.
/// Phase 1 ships `NoopSpeciesClassifier`; the trained model drops in later.
public protocol SpeciesClassifier: Sendable {
    func classify(imageData: Data) async -> [SpeciesCandidate]
}

/// Phase-1 placeholder: no model yet, so it returns no candidates and the app
/// falls back to manual field-guide identification.
public struct NoopSpeciesClassifier: SpeciesClassifier {
    public init() {}

    public func classify(imageData: Data) async -> [SpeciesCandidate] {
        []
    }
}
