import Foundation
import CoastalCore

// MARK: - Test doubles

/// Records uploads; can be told to fail a number of times first.
actor MockUploader: SightingUploader {
    private(set) var uploadedIDs: [UUID] = []
    private var failuresRemaining: Int

    init(failuresRemaining: Int = 0) { self.failuresRemaining = failuresRemaining }

    enum UploadError: Error { case network }

    func upload(_ sighting: Sighting) async throws {
        if failuresRemaining > 0 {
            failuresRemaining -= 1
            throw UploadError.network
        }
        uploadedIDs.append(sighting.id)
    }

    var uploadCount: Int { uploadedIDs.count }
}

// MARK: - Models

func runModelSpecs(_ h: Harness) {
    h.equal(CoastalCore.schemaVersion, 1, "schemaVersion is 1")

    h.expect(SpeciesCategory.allCases.contains(.turtle), "SpeciesCategory is CaseIterable")
    let catData = try! JSONEncoder().encode(SpeciesCategory.coral)
    h.equal(String(data: catData, encoding: .utf8), "\"coral\"", "SpeciesCategory encodes to raw string")

    let cond = try! JSONDecoder().decode(Condition.self, from: Data("\"stranded\"".utf8))
    h.equal(cond, .stranded, "Condition decodes from raw string")

    h.equal(Set([UrgencyLevel.info, .caution, .urgent]).count, 3, "UrgencyLevel has three levels")
    h.equal(SyncStatus.pending.rawValue, "pending", "SyncStatus.pending raw value")

    let species = Species(
        id: "loggerhead-sea-turtle", commonName: "Loggerhead Sea Turtle",
        scientificName: "Caretta caretta", category: .turtle, protectedStatus: .protected,
        traits: ["large head", "reddish-brown shell"], referencePhotoNames: ["loggerhead-1"],
        protocolIDs: ["loggerhead-injured"]
    )
    let sData = try! JSONEncoder().encode(species)
    let sDecoded = try! JSONDecoder().decode(Species.self, from: sData)
    h.equal(sDecoded, species, "Species round-trips through JSON")

    let proto = ResponseProtocol(
        id: "loggerhead-injured", speciesID: "loggerhead-sea-turtle", condition: .injured,
        urgency: .urgent, dos: ["Keep your distance"], donts: ["Do not touch"],
        contactName: "FWC Wildlife Alert", contactPhone: "888-404-3922"
    )
    let pData = try! JSONEncoder().encode(proto)
    let pDecoded = try! JSONDecoder().decode(ResponseProtocol.self, from: pData)
    h.equal(pDecoded, proto, "ResponseProtocol round-trips through JSON")

    var sighting = Sighting(speciesID: nil, condition: .unknown, notes: "")
    h.equal(sighting.syncStatus, .pending, "Sighting defaults to pending sync")
    h.expect(sighting.photoFilenames.isEmpty, "Sighting defaults to no photos")
    h.isNil(sighting.latitude, "Sighting defaults to no latitude")
    h.isNil(sighting.shownProtocolID, "Sighting defaults to no shown protocol")

    sighting.speciesID = "loggerhead-sea-turtle"
    sighting.condition = .injured
    sighting.syncStatus = .synced
    h.equal(sighting.speciesID, "loggerhead-sea-turtle", "Sighting speciesID is mutable")
    h.equal(sighting.condition, .injured, "Sighting condition is mutable")
    h.equal(sighting.syncStatus, .synced, "Sighting syncStatus is mutable")
}

// MARK: - Content

func runContentSpecs(_ h: Harness) {
    let bundle = try! ContentBundle.loadBundled()
    h.expect(!bundle.species.isEmpty, "Bundled species loaded")
    h.expect(!bundle.protocols.isEmpty, "Bundled protocols loaded")

    h.equal(bundle.species(withID: "loggerhead-sea-turtle")?.commonName,
            "Loggerhead Sea Turtle", "Species lookup by ID")
    h.isNil(bundle.species(withID: "does-not-exist"), "Unknown species ID returns nil")

    let protos = bundle.protocols(forSpeciesID: "loggerhead-sea-turtle")
    h.equal(protos.count, 3, "Loggerhead has 3 protocols")
    h.expect(protos.allSatisfy { $0.speciesID == "loggerhead-sea-turtle" },
             "All returned protocols belong to the species")

    h.equal(bundle.species(inCategory: .invasive).map(\.id), ["red-lionfish"],
            "Invasive category contains only lionfish")

    // Validator
    let issues = ContentValidator.validate(bundle)
    h.equal(issues, [], "Bundled content has no validation issues: \(issues)")

    let orphan = Species(id: "orphan", commonName: "Orphan", scientificName: "X y",
                         category: .other, protectedStatus: .common,
                         traits: [], referencePhotoNames: [], protocolIDs: [])
    h.expect(ContentValidator.validate(ContentBundle(species: [orphan], protocols: []))
                .contains(.speciesHasNoProtocol("orphan")),
             "Detects species without protocol")

    let ghost = ResponseProtocol(id: "ghost", speciesID: "missing", condition: .unknown,
                                 urgency: .info, dos: ["x"], donts: [],
                                 contactName: "FWC", contactPhone: "888-404-3922")
    h.expect(ContentValidator.validate(ContentBundle(species: [], protocols: [ghost]))
                .contains(.protocolReferencesUnknownSpecies(protocolID: "ghost", speciesID: "missing")),
             "Detects protocol referencing unknown species")

    let s = Species(id: "s", commonName: "S", scientificName: "S s", category: .other,
                    protectedStatus: .common, traits: [], referencePhotoNames: [], protocolIDs: ["p"])
    let blank = ResponseProtocol(id: "p", speciesID: "s", condition: .unknown, urgency: .info,
                                 dos: ["x"], donts: [], contactName: "FWC", contactPhone: "   ")
    h.expect(ContentValidator.validate(ContentBundle(species: [s], protocols: [blank]))
                .contains(.protocolHasNoContact("p")),
             "Detects protocol with empty contact phone")
}

// MARK: - Logic

func runSelectorSpecs(_ h: Harness) {
    let bundle = try! ContentBundle.loadBundled()
    let selector = ProtocolSelector(protocols: bundle.protocols)

    h.equal(selector.select(speciesID: "loggerhead-sea-turtle", condition: .injured)?.id,
            "loggerhead-injured", "Exact match on species + condition")
    h.equal(selector.select(speciesID: "loggerhead-sea-turtle", condition: .entangled)?.id,
            "loggerhead-unknown", "Falls back to unknown-condition protocol")
    h.isNil(selector.select(speciesID: "no-such-species", condition: .injured),
            "Returns nil when species has no protocols")
}

// MARK: - Sync (async)

func runSyncSpecs(_ h: Harness) async {
    func sighting() -> Sighting {
        Sighting(speciesID: "loggerhead-sea-turtle", condition: .injured, notes: "test")
    }

    // Success path
    let ok = MockUploader()
    let q1 = SyncQueue(uploader: ok)
    await q1.enqueue(sighting())
    let r1 = await q1.flush()
    h.equal(r1.count, 1, "Flush attempts one sighting")
    h.equal(r1.first?.syncStatus, .synced, "Uploaded sighting marked synced")
    h.equal(await ok.uploadCount, 1, "Uploader received one upload")
    h.equal(await q1.pendingCount(), 0, "Synced sighting leaves the queue")

    // Failure path
    let failing = MockUploader(failuresRemaining: 1)
    let q2 = SyncQueue(uploader: failing)
    await q2.enqueue(sighting())
    let r2 = await q2.flush()
    h.equal(r2.first?.syncStatus, .failed, "Failed upload marked failed")
    h.equal(await q2.pendingCount(), 1, "Failed sighting stays queued")

    // Retry path
    let retry = MockUploader(failuresRemaining: 1)
    let q3 = SyncQueue(uploader: retry)
    await q3.enqueue(sighting())
    _ = await q3.flush()              // first attempt fails
    let r3 = await q3.flush()         // retry succeeds
    h.equal(r3.first?.syncStatus, .synced, "Retry after failure eventually syncs")
    h.equal(await q3.pendingCount(), 0, "Queue empty after successful retry")
}

// MARK: - Integration (async)

func runIntegrationSpec(_ h: Harness) async {
    // 1. Load + validate bundled content (offline, first launch).
    let bundle = try! ContentBundle.loadBundled()
    h.equal(ContentValidator.validate(bundle), [], "Integration: content valid offline")

    // 2. Identify species via field guide.
    let species = bundle.species(withID: "loggerhead-sea-turtle")
    h.notNil(species, "Integration: species identified")

    // 3. Assess condition -> select protocol.
    let selector = ProtocolSelector(protocols: bundle.protocols)
    let proto = selector.select(speciesID: species!.id, condition: .injured)
    h.equal(proto?.urgency, .urgent, "Integration: injured turtle is urgent")
    h.equal(proto?.contactPhone, "888-404-3922", "Integration: protocol has FWC contact")

    // 4. Create the sighting locally (still offline).
    let sighting = Sighting(
        speciesID: species!.id, condition: .injured,
        notes: "On the beach near the dunes",
        latitude: 25.79, longitude: -80.13, shownProtocolID: proto?.id
    )

    // 5. Queue, then sync once signal returns.
    let uploader = MockUploader()
    let queue = SyncQueue(uploader: uploader)
    await queue.enqueue(sighting)
    let results = await queue.flush()
    h.equal(results.first?.syncStatus, .synced, "Integration: sighting syncs")
    h.equal(await uploader.uploadCount, 1, "Integration: one upload performed")
    h.equal(await queue.pendingCount(), 0, "Integration: queue empty after sync")
}
