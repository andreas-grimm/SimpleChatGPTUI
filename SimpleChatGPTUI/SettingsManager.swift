//
//  SettingsManager.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//

import Foundation
import Observation

/// Manages application settings with local persistence
/// Stores API key, model, and temperature using UserDefaults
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
        // Default API key from OpenAIConfig (will be replaced when user enters their own)
        static let apiKey = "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"
    }
    
    /// Published properties for SwiftUI binding
    var apiKey: String {
        didSet {
            UserDefaults.standard.set(apiKey, forKey: Keys.apiKey)
        }
    }
    
    var model: String {
        didSet {
            UserDefaults.standard.set(model, forKey: Keys.model)
        }
    }
    
    var temperature: Double {
        didSet {
            UserDefaults.standard.set(temperature, forKey: Keys.temperature)
        }
    }
    
    /// Private initializer to enforce singleton pattern
    /// Loads saved settings from UserDefaults or uses defaults
    private init() {
        // Load API key from UserDefaults, or use default if not set
        // When user enters a key, it will replace this default value
        if let storedKey = UserDefaults.standard.string(forKey: Keys.apiKey), !storedKey.isEmpty {
            self.apiKey = storedKey
        } else {
            self.apiKey = Defaults.apiKey
        }
        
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
        apiKey = Defaults.apiKey
        model = Defaults.model
        temperature = Defaults.temperature
    }
}

