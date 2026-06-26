import SwiftUI

@main
struct JMComicNextApp: App {
    @StateObject private var apiClient = JMAPIClient.shared
    @StateObject private var library = LocalLibraryStore()

    var body: some Scene {
        WindowGroup {
            ZStack {
                ContentView()
                    .environmentObject(apiClient)
                    .environmentObject(library)

                if library.passcodeEnabled && !library.isUnlocked {
                    LockGateView()
                        .environmentObject(library)
                }
            }
        }
    }
}
