//
//  SettingsView.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//
//  This file contains the settings/preferences UI where users can configure:
//  - OpenAI API key (with show/hide toggle for security)
//  - Model selection (e.g., gpt-3.5-turbo, gpt-4)
//  - Temperature setting (slider for response creativity)
//
//  **Key SwiftUI Concepts:**
//  - @Bindable: Creates two-way bindings with @Observable objects
//  - @Environment: Accesses environment values (like dismiss)
//  - @State: Local view state (show/hide API key)
//  - Form: Native macOS form styling
//  - Sheet presentation: Modal overlay window
//

import SwiftUI

/// Settings view for configuring OpenAI API settings
///
/// This view is presented as a sheet (modal overlay) when the user clicks
/// "Settings..." in the menu or the gear icon in the header.
///
/// **View Structure:**
/// ```
/// SettingsView
///   ├── Header (title and icon)
///   ├── Form (settings fields)
///   │   ├── API Key section (with show/hide toggle)
///   │   ├── Model section (text field)
///   │   └── Temperature section (slider)
///   └── Footer (Reset and Done buttons)
/// ```
///
/// **Data Binding:**
/// All settings are bound directly to `SettingsManager.shared`. Changes are
/// automatically saved via the `didSet` observers in SettingsManager.
struct SettingsView: View {
    /// Reference to the shared settings manager
    ///
    /// `@Bindable` is used with `@Observable` objects to create two-way bindings.
    /// It's similar to `@ObservedObject` but works with the new `@Observable` macro.
    ///
    /// **Why @Bindable?**
    /// - Allows direct binding: `TextField(..., text: $settings.apiKey)`
    /// - Changes automatically trigger UI updates
    /// - Changes automatically save (via SettingsManager's didSet)
    ///
    /// **Binding Example:**
    /// ```swift
    /// TextField("API Key", text: $settings.apiKey)
    /// // When user types, settings.apiKey updates
    /// // When settings.apiKey changes, TextField updates
    /// ```
    @Bindable private var settings = SettingsManager.shared
    
    /// Environment variable to dismiss the sheet
    ///
    /// `@Environment(\.dismiss)` is a SwiftUI environment value that provides
    /// a function to dismiss the current sheet/modal presentation.
    ///
    /// **Usage:**
    /// ```swift
    /// Button("Done") {
    ///     dismiss()  // Closes the settings sheet
    /// }
    /// ```
    ///
    /// **Why @Environment?**
    /// - SwiftUI automatically provides this in sheet contexts
    /// - No need to pass a closure from parent view
    /// - Clean, declarative API
    @Environment(\.dismiss) private var dismiss
    
    /// State for showing/hiding API key
    ///
    /// This is local view state (not persisted). It controls whether the API key
    /// is displayed as plain text or hidden (SecureField).
    ///
    /// **Why @State?**
    /// - This is UI-only state (doesn't need to be shared)
    /// - Toggles between TextField (show) and SecureField (hide)
    /// - Changes trigger UI update (eye icon changes, field type changes)
    @State private var showApiKey = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
            
            // Settings form
            // Form provides native macOS form styling (grouped sections, proper spacing)
            // .formStyle(.grouped) creates the standard macOS preferences look
            Form {
                Section {
                    // API Key field with show/hide toggle
                    // VStack arranges label, input field, and help text vertically
                    VStack(alignment: .leading, spacing: 8) {
                        Text("API Key")
                            .font(.headline)  // Bold label
                        
                        // HStack contains the input field and toggle button
                        HStack {
                            // Conditional rendering: Show TextField or SecureField
                            // TextField: Shows plain text (when showApiKey is true)
                            // SecureField: Hides text with dots (when showApiKey is false)
                            if showApiKey {
                                // Plain text field - user can see what they're typing
                                TextField("Enter your OpenAI API key", text: $settings.apiKey)
                                    .textFieldStyle(.roundedBorder)  // Native macOS border style
                            } else {
                                // Secure field - hides text for privacy (default)
                                SecureField("Enter your OpenAI API key", text: $settings.apiKey)
                                    .textFieldStyle(.roundedBorder)
                            }
                            
                            // Toggle button to show/hide API key
                            // .toggle() switches the boolean value
                            Button(action: { showApiKey.toggle() }) {
                                // Conditional icon: eye (show) or eye.slash (hide)
                                Image(systemName: showApiKey ? "eye.slash" : "eye")
                                    .foregroundStyle(.secondary)  // Muted color
                            }
                            .buttonStyle(.plain)  // No button background, just icon
                            .help(showApiKey ? "Hide API key" : "Show API key")  // Tooltip
                        }
                        
                        // Help text explaining privacy/security
                        Text("Your API key is stored locally and never shared.")
                            .font(.caption)  // Small font
                            .foregroundStyle(.secondary)  // Muted color
                    }
                    .padding(.vertical, 4)  // Vertical spacing around section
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

