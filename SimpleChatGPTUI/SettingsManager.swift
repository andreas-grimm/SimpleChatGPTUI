//
//  SettingsManager.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//
//  This file manages application settings with local persistence.
//  It uses UserDefaults to store settings and the @Observable macro for SwiftUI integration.
//
//  **Key Concepts:**
//  - @Observable: Modern SwiftUI property observation (replaces ObservableObject)
//  - UserDefaults: Simple key-value storage for user preferences
//  - Singleton Pattern: Single shared instance across the app
//  - Property Observers: didSet automatically saves to UserDefaults
//

import Foundation
import Observation

/// Manages application settings with local persistence
///
/// This class stores and manages user settings (API key, model, temperature).
/// Settings are automatically saved to UserDefaults when changed, and loaded
/// when the app starts.
///
/// **@Observable Macro:**
/// The `@Observable` macro (introduced in iOS 17/macOS 14) is a modern replacement
/// for `ObservableObject`. It automatically makes properties observable by SwiftUI.
/// Benefits:
/// - Simpler syntax (no need for @Published)
/// - Better performance
/// - Automatic observation tracking
///
/// **UserDefaults:**
/// UserDefaults is Apple's simple key-value storage system. It's perfect for:
/// - Small amounts of data (settings, preferences)
/// - Data that persists between app launches
/// - Simple key-value pairs (strings, numbers, booleans)
///
/// **Storage Location:**
/// On macOS, UserDefaults are stored in:
/// `~/Library/Preferences/com.yourcompany.SimpleChatGPTUI.plist`
///
/// **Singleton Pattern:**
/// Only one instance exists (`SettingsManager.shared`). This ensures:
/// - All parts of the app use the same settings
/// - Settings are consistent across views
/// - Easy access from anywhere: `SettingsManager.shared.apiKey`
///
/// **Usage Example:**
/// ```swift
/// let settings = SettingsManager.shared
/// settings.apiKey = "sk-..."  // Automatically saved to UserDefaults
/// let model = settings.model   // Loaded from UserDefaults or default
/// ```
@Observable class SettingsManager {
    /// Shared singleton instance
    static let shared = SettingsManager()
    
    /// UserDefaults keys for stored settings
    private enum Keys {
        static let apiKey = "openai_api_key"
        static let model = "openai_model"
        static let temperature = "openai_temperature"
    }
    
    /// Default values for settings
    private enum Defaults {
        static let model = "gpt-3.5-turbo"
        static let temperature = 0.7
        // Default API key (empty - user must enter their own key)
        static let apiKey = ""
    }
    
    // MARK: - Observable Properties
    
    /// OpenAI API key for authenticating requests
    ///
    /// **Property Observer (didSet):**
    /// The `didSet` block runs automatically whenever this property is set.
    /// This ensures settings are saved immediately when changed - no manual save needed.
    ///
    /// **How it works:**
    /// 1. Code sets `settings.apiKey = "sk-..."`
    /// 2. `didSet` automatically runs
    /// 3. Value is saved to UserDefaults
    /// 4. Value persists even after app closes
    ///
    /// **SwiftUI Binding:**
    /// In SwiftUI, you can bind this directly to a TextField:
    /// ```swift
    /// TextField("API Key", text: $settings.apiKey)
    /// ```
    /// The `$` creates a two-way binding - changes in UI update this property,
    /// and changes to this property update the UI.
    var apiKey: String {
        didSet {
            // Automatically save to UserDefaults whenever the value changes
            // UserDefaults.standard is the default user preferences store
            UserDefaults.standard.set(apiKey, forKey: Keys.apiKey)
        }
    }
    
    /// Model identifier to use for API requests
    ///
    /// Examples: "gpt-3.5-turbo", "gpt-4", "gpt-4-turbo"
    /// Default: "gpt-3.5-turbo"
    ///
    /// **Automatic Persistence:**
    /// Like `apiKey`, this is automatically saved when changed.
    var model: String {
        didSet {
            // Save to UserDefaults immediately when changed
            UserDefaults.standard.set(model, forKey: Keys.model)
        }
    }
    
    /// Temperature setting for API requests (0.0-2.0)
    ///
    /// Controls response creativity:
    /// - Lower (0.0-0.5): More focused, deterministic
    /// - Medium (0.7): Balanced (default)
    /// - Higher (1.0-2.0): More creative, varied
    ///
    /// **Type: Double**
    /// Double is a floating-point number (can have decimals).
    /// Used instead of Float for better precision.
    var temperature: Double {
        didSet {
            // Save to UserDefaults immediately when changed
            UserDefaults.standard.set(temperature, forKey: Keys.temperature)
        }
    }
    
    // MARK: - Initialization
    
    /// Private initializer to enforce singleton pattern
    ///
    /// This initializer is called only once when `SettingsManager.shared` is first accessed.
    /// It loads saved settings from UserDefaults or uses default values if nothing is saved.
    ///
    /// **Why private?**
    /// Prevents creating new instances. Only `SettingsManager.shared` can be used.
    ///
    /// **Loading Strategy:**
    /// - First, try to load from UserDefaults (user's saved settings)
    /// - If not found or empty, use default values
    /// - This ensures the app always has valid settings, even on first launch
    private init() {
        // Load API key from UserDefaults
        // `if let` safely unwraps the optional (nil if key doesn't exist)
        // `!storedKey.isEmpty` ensures we don't use empty strings
        if let storedKey = UserDefaults.standard.string(forKey: Keys.apiKey), !storedKey.isEmpty {
            // Found a saved key - use it
            self.apiKey = storedKey
        } else {
            // No saved key or empty - use default (empty string, user must enter one)
            self.apiKey = Defaults.apiKey
        }
        
        // Load model from UserDefaults
        // `??` is the nil-coalescing operator: use right side if left side is nil
        // If no saved model, use the default "gpt-3.5-turbo"
        self.model = UserDefaults.standard.string(forKey: Keys.model) ?? Defaults.model
        
        // Load temperature from UserDefaults
        // Temperature is a Double, so we need special handling
        // First check if the key exists (using .object(forKey:))
        // If it exists, load it; otherwise use default
        if UserDefaults.standard.object(forKey: Keys.temperature) != nil {
            // Key exists - load the saved value
            self.temperature = UserDefaults.standard.double(forKey: Keys.temperature)
        } else {
            // Key doesn't exist - use default (0.7)
            self.temperature = Defaults.temperature
        }
    }
    
    // MARK: - Validation & Utilities
    
    /// Validates that all required settings are configured
    ///
    /// This is used before making API calls to ensure we have the necessary
    /// information (especially the API key).
    ///
    /// **Validation Logic:**
    /// - Trims whitespace from API key
    /// - Checks if result is non-empty
    /// - Returns true only if API key is configured
    ///
    /// **Usage:**
    /// ```swift
    /// guard SettingsManager.shared.isConfigured else {
    ///     // Show error: "Please enter API key in settings"
    ///     return
    /// }
    /// ```
    ///
    /// - Returns: `true` if API key is set (non-empty after trimming), `false` otherwise
    var isConfigured: Bool {
        // Trim whitespace (spaces, newlines, etc.) and check if anything remains
        return !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    /// Resets all settings to default values
    ///
    /// This is useful for:
    /// - Testing: Reset to known state
    /// - User preference: "Reset to Defaults" button in settings
    /// - Error recovery: Reset corrupted settings
    ///
    /// **What happens:**
    /// - Sets all properties to their default values
    /// - `didSet` observers automatically save to UserDefaults
    /// - UI updates automatically (thanks to @Observable)
    func resetToDefaults() {
        // Setting these properties triggers didSet, which saves to UserDefaults
        apiKey = Defaults.apiKey      // Empty string
        model = Defaults.model        // "gpt-3.5-turbo"
        temperature = Defaults.temperature  // 0.7
    }
}

