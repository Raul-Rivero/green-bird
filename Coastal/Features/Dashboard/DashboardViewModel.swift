import Foundation
import SwiftData
import Observation
import CoastalCore

@MainActor @Observable
final class DashboardViewModel {
    var profile: UserProfile?
    var tasks: [VolunteerTask] = []
    var pendingSyncCount = 0
    var isOffline = false
    var isLoading = false

    /// Loads profile + tasks online (caching to SwiftData); on failure falls
    /// back to the SwiftData cache so the dashboard works offline.
    func load(auth: any AuthProvider, profile profileProvider: any ProfileProvider, context: ModelContext) async {
        isLoading = true
        defer { isLoading = false }

        guard let session = await auth.currentSession() else {
            isOffline = true
            return
        }

        // Show saved data first: on a weak signal the fetch can take a minute to fail.
        loadFromCache(context: context, userID: session.userID)
        refreshPendingCount(context: context, userID: session.userID)

        do {
            let fetchedProfile = try await profileProvider.profile(for: session.userID)
            let fetchedTasks = try await profileProvider.assignedTasks(for: session.userID)
            profile = fetchedProfile
            tasks = fetchedTasks
            isOffline = false
            cache(profile: fetchedProfile, tasks: fetchedTasks, context: context)
        } catch {
            isOffline = true
        }
        refreshPendingCount(context: context, userID: session.userID)
    }

    var greeting: String {
        let first = profile?.displayName.split(separator: " ").first.map(String.init) ?? "there"
        return "Hello, \(first)"
    }

    /// Tasks still pending, soonest due first.
    var pendingTasks: [VolunteerTask] {
        tasks.filter { $0.status == .pending }.sorted { $0.dueDate < $1.dueDate }
    }

    private func loadFromCache(context: ModelContext, userID: UUID) {
        let profiles = (try? context.fetch(FetchDescriptor<UserProfileRecord>())) ?? []
        profile = profiles.first { $0.id == userID }?.toValue()
        let taskRecords = (try? context.fetch(FetchDescriptor<VolunteerTaskRecord>())) ?? []
        tasks = taskRecords.map { $0.toValue() }.filter { $0.assignedToUserID == userID }
    }

    private func cache(profile: UserProfile, tasks: [VolunteerTask], context: ModelContext) {
        // Replace cached profile + tasks wholesale (single-user client).
        for existing in (try? context.fetch(FetchDescriptor<UserProfileRecord>())) ?? [] {
            context.delete(existing)
        }
        for existing in (try? context.fetch(FetchDescriptor<VolunteerTaskRecord>())) ?? [] {
            context.delete(existing)
        }
        context.insert(UserProfileRecord(from: profile))
        for task in tasks { context.insert(VolunteerTaskRecord(from: task)) }
        try? context.save()
    }

    func refreshPendingCount(context: ModelContext, userID: UUID?) {
        pendingSyncCount = SightingRecord.unsynced(in: context, userID: userID).count
    }
}
