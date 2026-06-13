import Foundation

/// Broad grouping used for field-guide filtering.
public enum SpeciesCategory: String, Codable, CaseIterable, Sendable {
    case turtle, manatee, coral, fish, invasive, bird, plant, jellyfish, ray, other
}

/// Conservation / legal status, drives urgency framing in the UI.
public enum ProtectedStatus: String, Codable, Sendable {
    case protected, endangered, invasive, common
}

/// The volunteer-assessed situation; also the key a protocol is matched on.
public enum Condition: String, Codable, CaseIterable, Sendable {
    case healthy, injured, stranded, nesting, bleached, dead, entangled, unknown
}

/// How quickly the volunteer must act.
public enum UrgencyLevel: String, Codable, Sendable {
    case info     // log only, no intervention
    case caution  // do not disturb, observe/monitor
    case urgent   // contact hotline immediately
}

/// Lifecycle of a sighting's upload state.
public enum SyncStatus: String, Codable, Sendable {
    case pending, syncing, synced, failed
}

/// The volunteer's role. Single role this iteration; reserved for future expansion.
public enum VolunteerRole: String, Codable, CaseIterable, Sendable {
    case volunteer
}

/// The kind of task a volunteer is assigned.
public enum TaskKind: String, Codable, CaseIterable, Sendable {
    case nestSurvey, photoLog, general
}

/// Whether an assigned task is still outstanding.
public enum TaskStatus: String, Codable, CaseIterable, Sendable {
    case pending, done
}
