//
//  SimpleChatGPTUIApp.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//

import SwiftUI
import Combine

/// Observable object to manage settings window state
class AppState: ObservableObject {
    @Published var showSettings = false
}

@main
struct SimpleChatGPTUIApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .sheet(isPresented: $appState.showSettings) {
                    SettingsView()
                }
                .environmentObject(appState)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 800, height: 600)
        .commands {
            CommandGroup(replacing: .appSettings) {
                Button("Settings...") {
                    appState.showSettings = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

