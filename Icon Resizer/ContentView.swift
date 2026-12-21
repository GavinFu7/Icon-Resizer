//
//  ContentView.swift
//  Icon Resizer
//
//  Created by Gavin on 21/12/2026.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("轉換", systemImage: "square.resize")
                }

            SettingsView()
                .tabItem {
                    Label("設定", systemImage: "gearshape")
                }
        }
    }
}

#Preview {
    ContentView()
        .environment(PresetStore())
}
