//
//  Icon_ResizerApp.swift
//  Icon Resizer
//
//  Created by Gavin on 21/12/2026.
//

import SwiftUI

@main
struct Icon_ResizerApp: App {
    @State private var presetStore = PresetStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(presetStore)
                .frame(minWidth: 720, minHeight: 560)
        }
        .defaultSize(width: 860, height: 640)
    }
}
