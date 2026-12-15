import Foundation
import SwiftData
import Observation
import CoastalCore

@MainActor @Observable
final class SettingsViewModel {
    var profile: UserProfile?
    var pendingCount = 0
    var isSyncing = false

    func load(context: ModelContext, userID: UUID?) {
        profile = ((try? context.fetch(FetchDescriptor<UserProfileRecord>())) ?? [])
            .first { $0.id == userID }?.toValue()
        refreshPendingCount(context: context, userID: userID)
    }

    func sync(context: ModelContext, uploader: any SightingUploader, userID: UUID?) async {
        isSyncing = true
        await SyncCoordinator.syncPending(context: context, uploader: uploader, userID: userID)
        isSyncing = false
        refreshPendingCount(context: context, userID: userID)
    }

    func signOut(using auth: AuthProvider, onSignOut: @MainActor () -> Void) async {
        await auth.signOut()
        onSignOut()
    }

    func refreshPendingCount(context: ModelContext, userID: UUID?) {
        pendingCount = SightingRecord.unsynced(in: context, userID: userID).count
    }
}
