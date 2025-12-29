//
//  SimpleChatGPTUIApp.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//
//  This file contains the main application entry point and app-level configuration.
//  It sets up the window, menu commands, and manages the settings sheet presentation.
//

import SwiftUI
import Combine

// MARK: - App State Management

/// Observable object to manage application-wide state
///
/// This class uses the ObservableObject protocol (from Combine framework) to allow
/// SwiftUI views to observe and react to state changes. When properties marked with
/// @Published change, any views observing this object will automatically update.
///
/// **Why use ObservableObject here?**
/// - We need to share state between the App struct and ContentView
/// - The App struct can't use @State for sharing with child views
/// - ObservableObject + @EnvironmentObject provides a clean way to share state
///
/// **Usage:**
/// - The `showSettings` property controls whether the settings sheet is visible
/// - Views can access this via @EnvironmentObject to show/hide the settings window
class AppState: ObservableObject {
    /// Controls the visibility of the settings sheet
    /// When set to `true`, the settings window is presented as a sheet overlay
    /// When set to `false`, the settings window is dismissed
    @Published var showSettings = false
}

// MARK: - Main Application

/// Main application entry point
///
/// This struct conforms to the `App` protocol, which is SwiftUI's way of defining
/// an application. The `@main` attribute tells Swift that this is the entry point.
///
/// **Key Concepts:**
/// - `@main`: Marks this as the application entry point (replaces main.swift)
/// - `App` protocol: Defines the structure and behavior of a SwiftUI app
/// - `Scene`: Represents a window or group of windows in the app
/// - `WindowGroup`: A scene that manages one or more windows
///
/// **Architecture:**
/// ```
/// SimpleChatGPTUIApp (App)
///   └── WindowGroup (Scene)
///       └── ContentView (Main UI)
///           └── .sheet() modifier (Settings overlay)
/// ```
@main
struct SimpleChatGPTUIApp: App {
    /// State object that manages app-wide state
    ///
    /// `@StateObject` creates and owns the AppState instance. This ensures:
    /// - The object persists for the lifetime of the app
    /// - Only one instance exists (singleton-like behavior)
    /// - The object is properly initialized before use
    ///
    /// **Note:** `@StateObject` is different from `@ObservedObject`:
    /// - `@StateObject`: Creates and owns the object (use in App/View that creates it)
    /// - `@ObservedObject`: Observes an object created elsewhere (use in child views)
    @StateObject private var appState = AppState()
    
    /// Defines the app's scene structure
    ///
    /// The `body` property returns a `Scene`, which defines what windows and
    /// UI elements the app displays. In this case, we use `WindowGroup` to create
    /// a standard window-based interface.
    var body: some Scene {
        // WindowGroup creates a window that can contain our main view
        WindowGroup {
            // ContentView is the main chat interface
            ContentView()
                // .sheet() modifier presents SettingsView as a modal sheet
                // when showSettings becomes true. The sheet automatically dismisses
                // when showSettings becomes false.
                .sheet(isPresented: $appState.showSettings) {
                    SettingsView()
                }
                // .environmentObject() makes appState available to all child views
                // via @EnvironmentObject. This allows ContentView to open settings.
                .environmentObject(appState)
        }
        // .windowStyle(.automatic) uses the default window style for macOS
        .windowStyle(.automatic)
        // .defaultSize() sets the initial window size when the app launches
        .defaultSize(width: 800, height: 600)
        // .commands() allows us to customize the app's menu bar
        .commands {
            // CommandGroup(replacing: .appSettings) replaces the default
            // "Preferences..." menu item with our custom "Settings..." item
            CommandGroup(replacing: .appSettings) {
                Button("Settings...") {
                    // When clicked, set showSettings to true, which triggers
                    // the .sheet() modifier to present SettingsView
                    appState.showSettings = true
                }
                // .keyboardShortcut() adds ⌘, (Command+Comma) as the keyboard shortcut
                // This is the standard macOS shortcut for preferences/settings
                .keyboardShortcut(",", modifiers: .command)
            }
        }
    }
}

