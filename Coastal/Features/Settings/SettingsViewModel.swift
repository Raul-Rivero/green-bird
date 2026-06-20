import Foundation
import SwiftData
import Observation
import CoastalCore

@MainActor @Observable
final class SettingsViewModel {
    var profile: UserProfile?
    var pendingCount = 0
    var isSyncing = false

    func load(context: ModelContext) {
        profile = (try? context.fetch(FetchDescriptor<UserProfileRecord>()))?.first?.toValue()
        refreshPendingCount(context: context)
    }

    func sync(context: ModelContext, uploader: any SightingUploader) async {
        isSyncing = true
        await SyncCoordinator.syncPending(context: context, uploader: uploader)
        isSyncing = false
        refreshPendingCount(context: context)
    }

    func signOut(using auth: AuthProvider, onSignOut: @MainActor () -> Void) async {
        await auth.signOut()
        onSignOut()
    }

    private func refreshPendingCount(context: ModelContext) {
        let pending = SyncStatus.pending.rawValue
        let failed = SyncStatus.failed.rawValue
        let descriptor = FetchDescriptor<SightingRecord>(
            predicate: #Predicate { $0.syncStatusRaw == pending || $0.syncStatusRaw == failed }
        )
        pendingCount = (try? context.fetchCount(descriptor)) ?? 0
    }
}
