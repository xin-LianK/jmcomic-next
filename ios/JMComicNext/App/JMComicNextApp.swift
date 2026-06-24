import SwiftUI

@main
struct JMComicNextApp: App {
    @StateObject private var apiClient = JMAPIClient.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(apiClient)
        }
    }
}
