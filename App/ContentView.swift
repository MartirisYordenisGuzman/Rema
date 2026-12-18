import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Group {
            #if os(macOS)
            sidebarNavigationLayout
            #else
            if sizeClass == .regular {
                sidebarNavigationLayout
            } else {
                compactTabLayout
            }
            #endif
        }
        .tint(RemaBrand.accent)
        .sheet(isPresented: $appState.showSettingsSheet) {
            SettingsView()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                SharedStore.syncSnapshot(from: modelContext, preferences: appState.widgetPreferences)
            }
        }
    }

    // MARK: - iPhone Compact TabView (YouVersion style)

    private var compactTabLayout: some View {
        TabView(selection: $appState.selectedTab) {
            NavigationStack {
                TodayView()
            }
            .tabItem {
                Label(AppTab.today.rawValue, systemImage: AppTab.today.icon)
            }
            .tag(AppTab.today)

            NavigationStack {
                BibleReaderView()
            }
            .tabItem {
                Label(AppTab.bible.rawValue, systemImage: AppTab.bible.icon)
            }
            .tag(AppTab.bible)

            NavigationStack {
                MemorizeLibraryView()
            }
            .tabItem {
                Label(AppTab.memorize.rawValue, systemImage: AppTab.memorize.icon)
            }
            .tag(AppTab.memorize)

            NavigationStack {
                WidgetStudioView()
            }
            .tabItem {
                Label(AppTab.widgets.rawValue, systemImage: AppTab.widgets.icon)
            }
            .tag(AppTab.widgets)
        }
    }

    // MARK: - iPad & macOS Sidebar SplitView

    private var sidebarNavigationLayout: some View {
        NavigationSplitView {
            List(selection: Binding<AppTab?>(
                get: { appState.selectedTab },
                set: { if let newTab = $0 { appState.selectedTab = newTab } }
            )) {
                Section("Rema") {
                    ForEach(AppTab.allCases) { tab in
                        Label(tab.rawValue, systemImage: tab.icon)
                            .tag(tab)
                    }
                }
            }
            .navigationTitle("Rema")
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        appState.showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .help("Ajustes")
                }
            }
        } detail: {
            NavigationStack {
                switch appState.selectedTab {
                case .today:
                    TodayView()
                case .bible:
                    BibleReaderView()
                case .memorize:
                    MemorizeLibraryView()
                case .widgets:
                    WidgetStudioView()
                }
            }
        }
    }
}
