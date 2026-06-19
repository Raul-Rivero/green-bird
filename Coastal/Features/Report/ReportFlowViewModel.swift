import Foundation
import SwiftData
import Observation
import CoastalCore

/// Drives the 4-step report flow and produces a persisted `Sighting`.
@MainActor @Observable
final class ReportFlowViewModel {
    enum Step: Int, CaseIterable { case capture, identify, assess, whatToDo }

    var step: Step = .capture

    // Capture
    var capturedPhotos: [Data] = []
    var notes: String = ""
    var latitude: Double?
    var longitude: Double?
    var manualLocationText: String = ""

    // Identify
    var selectedSpeciesID: String?
    var classifierCandidates: [SpeciesCandidate] = []
    var isClassifying = false

    // Assess
    var condition: Condition = .unknown

    // What to do
    private(set) var resolvedProtocol: ResponseProtocol?

    // Save
    private(set) var didSave = false

    private var bundle = ContentBundle(species: [], protocols: [])

    func configure(bundle: ContentBundle) {
        self.bundle = bundle
    }

    var species: [Species] { bundle.species }

    func species(inCategory category: SpeciesCategory?) -> [Species] {
        let list = category.map { c in bundle.species.filter { $0.category == c } } ?? bundle.species
        return list.sorted { $0.commonName < $1.commonName }
    }

    var selectedSpecies: Species? {
        selectedSpeciesID.flatMap { bundle.species(withID: $0) }
    }

    var canAdvanceFromIdentify: Bool { selectedSpeciesID != nil }

    /// Runs the (no-op this round) classifier and stores ranked candidates.
    func runClassifier(_ classifier: any SpeciesClassifier) async {
        guard let data = capturedPhotos.first else { return }
        isClassifying = true
        classifierCandidates = await classifier.classify(imageData: data)
        isClassifying = false
    }

    /// Applies a manually entered "lat, lon" string, if valid.
    func applyManualLocation() {
        if let c = CoordinateParsing.parse(manualLocationText) {
            latitude = c.latitude
            longitude = c.longitude
        }
    }

    /// Resolves the expert protocol for the chosen species + condition.
    func resolveProtocol() {
        guard let speciesID = selectedSpeciesID else { resolvedProtocol = nil; return }
        let selector = ProtocolSelector(protocols: bundle.protocols)
        resolvedProtocol = selector.select(speciesID: speciesID, condition: condition)
    }

    /// Persists photos + the sighting to SwiftData and enqueues for sync.
    func save(context: ModelContext, photoStore: PhotoStore, syncQueue: SyncQueue) async {
        guard selectedSpeciesID != nil else { return }
        var filenames: [String] = []
        for data in capturedPhotos {
            if let name = try? photoStore.save(data) { filenames.append(name) }
        }
        let sighting = Sighting(
            speciesID: selectedSpeciesID,
            condition: condition,
            notes: notes,
            latitude: latitude,
            longitude: longitude,
            photoFilenames: filenames,
            shownProtocolID: resolvedProtocol?.id,
            syncStatus: .pending
        )
        context.insert(SightingRecord(from: sighting))
        try? context.save()
        await syncQueue.enqueue(sighting)
        didSave = true
    }

    func reset() {
        step = .capture
        capturedPhotos = []
        notes = ""
        latitude = nil; longitude = nil; manualLocationText = ""
        selectedSpeciesID = nil
        classifierCandidates = []
        condition = .unknown
        resolvedProtocol = nil
        didSave = false
    }
}
