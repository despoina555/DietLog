import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            CalendarView()
                .tabItem {
                    Label("Log", systemImage: "calendar")
                }

            TemplateListView()
                .tabItem {
                    Label("Templates", systemImage: "list.bullet.rectangle")
                }

            FavouritesView()
                .tabItem {
                    Label("Favourites", systemImage: "star.fill")
                }

            ExportView()
                .tabItem {
                    Label("Export", systemImage: "square.and.arrow.up")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}
