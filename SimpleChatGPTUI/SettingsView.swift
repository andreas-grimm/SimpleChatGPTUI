//
//  SettingsView.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//

import SwiftUI

/// Settings view for configuring OpenAI API settings
/// Allows users to enter API key, model, and temperature
struct SettingsView: View {
    /// Reference to the shared settings manager
    @ObservedObject private var settings = SettingsManager.shared
    
    /// Environment variable to dismiss the sheet
    @Environment(\.dismiss) private var dismiss
    
    /// State for showing/hiding API key
    @State private var showApiKey = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
            
            // Settings form
            Form {
                Section {
                    // API Key field
                    VStack(alignment: .leading, spacing: 8) {
                        Text("API Key")
                            .font(.headline)
                        
                        HStack {
                            if showApiKey {
                                TextField("Enter your OpenAI API key", text: $settings.apiKey)
                                    .textFieldStyle(.roundedBorder)
                            } else {
                                SecureField("Enter your OpenAI API key", text: $settings.apiKey)
                                    .textFieldStyle(.roundedBorder)
                            }
                            
                            Button(action: { showApiKey.toggle() }) {
                                Image(systemName: showApiKey ? "eye.slash" : "eye")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .help(showApiKey ? "Hide API key" : "Show API key")
                        }
                        
                        Text("Your API key is stored locally and never shared.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                
                Section {
                    // Model selection
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Model")
                            .font(.headline)
                        
                        TextField("Model name (e.g., gpt-3.5-turbo, gpt-4)", text: $settings.model)
                            .textFieldStyle(.roundedBorder)
                        
                        Text("Common models: gpt-3.5-turbo, gpt-4, gpt-4-turbo")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                
                Section {
                    // Temperature slider
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Temperature")
                            .font(.headline)
                        
                        HStack {
                            Slider(value: $settings.temperature, in: 0...2, step: 0.1)
                            
                            Text(String(format: "%.1f", settings.temperature))
                                .frame(width: 40)
                                .font(.system(.body, design: .monospaced))
                        }
                        
                        Text("Lower values (0.0-0.5) = more focused, higher values (1.0-2.0) = more creative")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .formStyle(.grouped)
            .padding()
            
            Divider()
            
            // Footer with buttons
            footerView
        }
        .frame(width: 500, height: 400)
    }
    
    /// Header section with title
    private var headerView: some View {
        HStack {
            Image(systemName: "gearshape.fill")
                .foregroundStyle(.blue)
                .font(.title2)
            
            Text("Settings")
                .font(.title2)
                .fontWeight(.semibold)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(.regularMaterial)
    }
    
    /// Footer with action buttons
    private var footerView: some View {
        HStack {
            Spacer()
            
            Button("Reset to Defaults") {
                settings.resetToDefaults()
            }
            .buttonStyle(.bordered)
            
            Button("Done") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(.regularMaterial)
    }
}

#Preview {
    SettingsView()
}

