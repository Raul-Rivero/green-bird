import Foundation
import UIKit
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
    var selectedSpeciesID: String? {
        didSet { if selectedSpeciesID != nil { isUnidentified = false } }
    }
    /// The volunteer chose "Not sure / not listed" instead of a species.
    private(set) var isUnidentified = false
    var classifierCandidates: [SpeciesCandidate] = []
    var isClassifying = false

    // Assess
    var condition: Condition = .unknown

    // What to do
    private(set) var resolvedProtocol: ResponseProtocol?

    // Save
    private(set) var didSave = false
    var saveError: String?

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

    var canAdvanceFromIdentify: Bool { selectedSpeciesID != nil || isUnidentified }

    func selectUnidentified() {
        selectedSpeciesID = nil
        isUnidentified = true
    }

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

    /// Persists photos + the sighting as one unit. If anything can't be written the
    /// report stays open with `saveError` set, so the volunteer can try again.
    func save(context: ModelContext, photoStore: PhotoStore, reporterUserID: UUID?) {
        guard canAdvanceFromIdentify else { return }
        saveError = nil
        var filenames: [String] = []
        var record: SightingRecord?
        do {
            for data in capturedPhotos { filenames.append(try photoStore.save(data)) }
            let sighting = Sighting(
                speciesID: selectedSpeciesID,
                condition: condition,
                notes: notes,
                latitude: latitude,
                longitude: longitude,
                photoFilenames: filenames,
                shownProtocolID: resolvedProtocol?.id,
                syncStatus: .pending,
                reporterUserID: reporterUserID
            )
            let newRecord = SightingRecord(from: sighting)
            record = newRecord
            context.insert(newRecord)
            try context.save()
            didSave = true
        } catch {
            if let record { context.delete(record) }
            filenames.forEach(photoStore.delete(named:))
            saveError = "Your report could not be saved. Free up some storage and try again."
        }
    }

    /// Library photos are often HEIC; everything downstream expects JPEG.
    func addPhoto(_ data: Data) {
        guard let jpeg = UIImage(data: data)?.jpegData(compressionQuality: 0.8) else { return }
        capturedPhotos.append(jpeg)
    }

    func reset() {
        step = .capture
        capturedPhotos = []
        notes = ""
        latitude = nil; longitude = nil; manualLocationText = ""
        selectedSpeciesID = nil
        isUnidentified = false
        saveError = nil
        classifierCandidates = []
        condition = .unknown
        resolvedProtocol = nil
        didSave = false
    }
}
