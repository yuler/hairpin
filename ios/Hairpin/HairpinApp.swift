import HairpinKit
import SwiftUI

@main
struct HairpinApp: App {
    @UIApplicationDelegateAdaptor(HairpinAppDelegate.self) private var appDelegate
    @State private var store = CompanionStore()
    @State private var syncManager = PhoneSyncManager()

    var body: some Scene {
        WindowGroup {
            CompanionHomeView(store: store, syncManager: syncManager)
                .environment(\.locale, store.language.resolvedLocale)
                .preferredColorScheme(store.theme == .dark ? .dark : .light)
                .onAppear {
                    syncManager.activate { incoming in
                        store.applySyncedPayload(incoming)
                    }
                    syncManager.push(store.makeSyncPayload())
                }
        }
    }
}
