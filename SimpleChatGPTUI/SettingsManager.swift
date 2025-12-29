//
//  SettingsManager.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//

import Foundation

/// Manages application settings with local persistence
/// Stores API key, model, and temperature using UserDefaults
class SettingsManager: ObservableObject {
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
    }
    
    /// Published properties for SwiftUI binding
    @Published var apiKey: String {
        didSet {
            UserDefaults.standard.set(apiKey, forKey: Keys.apiKey)
        }
    }
    
    @Published var model: String {
        didSet {
            UserDefaults.standard.set(model, forKey: Keys.model)
        }
    }
    
    @Published var temperature: Double {
        didSet {
            UserDefaults.standard.set(temperature, forKey: Keys.temperature)
        }
    }
    
    /// Private initializer to enforce singleton pattern
    /// Loads saved settings from UserDefaults or uses defaults
    private init() {
        // Load API key from UserDefaults (empty string if not set)
        self.apiKey = UserDefaults.standard.string(forKey: Keys.apiKey) ?? ""
        
        // Load model from UserDefaults or use default
        self.model = UserDefaults.standard.string(forKey: Keys.model) ?? Defaults.model
        
        // Load temperature from UserDefaults or use default
        // If not set or invalid, use default value
        if UserDefaults.standard.object(forKey: Keys.temperature) != nil {
            self.temperature = UserDefaults.standard.double(forKey: Keys.temperature)
        } else {
            self.temperature = Defaults.temperature
        }
    }
    
    /// Validates that all required settings are configured
    /// - Returns: True if API key is set (non-empty)
    var isConfigured: Bool {
        return !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    /// Resets all settings to default values
    func resetToDefaults() {
        apiKey = ""
        model = Defaults.model
        temperature = Defaults.temperature
    }
}

