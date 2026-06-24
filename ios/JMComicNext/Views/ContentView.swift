import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var api: JMAPIClient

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

            SettingsView()
                .tabItem {
                    Label("设置", systemImage: "slider.horizontal.3")
                }
        }
        .tint(JMDesign.teal)
    }
}
