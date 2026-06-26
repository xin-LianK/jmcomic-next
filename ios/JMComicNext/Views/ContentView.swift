import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var api: JMAPIClient
    @EnvironmentObject private var library: LocalLibraryStore

    var body: some View {
        TabView {
            ExploreView()
                .tabItem {
                    Label("发现", systemImage: "scope")
                }

            SearchView()
                .tabItem {
                    Label("搜索", systemImage: "magnifyingglass")
                }

            LibraryView()
                .tabItem {
                    Label("书架", systemImage: "books.vertical")
                }

            DownloadsView()
                .tabItem {
                    Label("下载", systemImage: "arrow.down.circle")
                }

            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "slider.horizontal.3")
                }
        }
        .tint(JMDesign.teal)
    }
}

#Preview("JMcomic Next") {
    ContentView()
        .environmentObject(JMAPIClient.shared)
        .environmentObject(LocalLibraryStore())
}
