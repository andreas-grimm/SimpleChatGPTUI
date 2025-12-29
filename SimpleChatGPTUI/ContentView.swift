//
//  ContentView.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//

import SwiftUI

// MARK: - Message Model

/// Represents a single message in the chat conversation
/// Conforms to Identifiable for use in SwiftUI ForEach loops
struct Message: Identifiable {
    /// Unique identifier for the message (required by Identifiable)
    let id = UUID()
    
    /// The text content of the message
    let text: String
    
    /// Whether this message was sent by the user (true) or received from ChatGPT (false)
    let isUser: Bool
    
    /// Timestamp when the message was created
    let timestamp: Date
}

// MARK: - Main Content View

/// Main chat interface view following Apple's Human Interface Guidelines
/// Provides a clean, modern UI for conversing with ChatGPT
struct ContentView: View {
    // MARK: - State Properties
    
    /// Array of all messages in the current conversation
    /// Maintains conversation history for context-aware responses
    @State private var messages: [Message] = []
    
    /// Current text in the input field
    @State private var inputText: String = ""
    
    /// Focus state for the input field (used to dismiss keyboard)
    @FocusState private var isInputFocused: Bool
    
    /// Whether an API request is currently in progress
    /// Used to show loading indicators and disable input during requests
    @State private var isLoading: Bool = false
    
    // MARK: - Dependencies
    
    /// Shared instance of the ChatGPT service for making API calls
    private let chatGPTService = ChatGPTService.shared
    
    /// Environment object for app state (settings window)
    @EnvironmentObject private var appState: AppState
    
    // MARK: - Body
    
    /// Main view body - three-section layout: header, messages, input
    var body: some View {
        VStack(spacing: 0) {
            headerView
            Divider()
            messagesView
            Divider()
            inputView
        }
        .frame(minWidth: 600, minHeight: 400)
    }
    
    // MARK: - View Components
    
    /// Header section with app title and action buttons
    /// Uses regularMaterial background for native macOS appearance
    private var headerView: some View {
        HStack {
            Image(systemName: "message.fill")
                .foregroundStyle(.blue)
                .font(.title2)
            
            Text("Chat")
                .font(.title2)
                .fontWeight(.semibold)
            
            Spacer()
            
            Button(action: openSettings) {
                Image(systemName: "gearshape")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Settings")
            
            Button(action: clearMessages) {
                Image(systemName: "trash")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Clear messages")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }
    
    /// Scrollable messages area with auto-scroll functionality
    /// Uses LazyVStack for efficient rendering of large message lists
    /// Automatically scrolls to newest message when conversation updates
    private var messagesView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    // Show empty state only when there are no messages and not loading
                    if messages.isEmpty && !isLoading {
                        emptyStateView
                    } else {
                        // Render all messages in the conversation
                        ForEach(messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                        
                        // Show loading indicator while waiting for API response
                        if isLoading {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Thinking...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Spacer(minLength: 60)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .id("loading")
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(NSColor.textBackgroundColor))
            // Auto-scroll to newest message when message count changes
            .onChange(of: messages.count) { _, _ in
                if let lastMessage = messages.last {
                    withAnimation {
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
            // Auto-scroll to loading indicator when request starts
            .onChange(of: isLoading) { _, newValue in
                if newValue {
                    withAnimation {
                        proxy.scrollTo("loading", anchor: .bottom)
                    }
                }
            }
        }
    }
    
    /// Empty state view shown when there are no messages
    /// Provides visual guidance to help users understand how to start a conversation
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            
            Text("Start a conversation")
                .font(.title3)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
            
            Text("Type a message below to begin")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.top, 60)
    }
    
    /// Input area with text field and send button
    /// Supports multi-line input (1-5 lines) and keyboard submission
    /// Shows loading spinner in send button during API requests
    private var inputView: some View {
        HStack(alignment: .bottom, spacing: 12) {
            TextField("Type a message...", text: $inputText, axis: .vertical)
                .textFieldStyle(.plain)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
                .focused($isInputFocused)
                .lineLimit(1...5)
                .onSubmit {
                    sendMessage()
                }
            
            Button(action: sendMessage) {
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.7)
                } else {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title2)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .tint((inputText.isEmpty || isLoading) ? .secondary : .blue)
            .disabled(inputText.isEmpty || isLoading)
            .help(isLoading ? "Sending..." : "Send message")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }
    
    // MARK: - Actions
    
    /// Sends the current input text as a message and requests a response from ChatGPT
    /// 
    /// This function:
    /// 1. Validates that input is not empty and no request is in progress
    /// 2. Adds the user's message to the conversation
    /// 3. Prepares the full conversation history for context
    /// 4. Makes an async API call to ChatGPT
    /// 5. Handles the response or any errors that occur
    ///
    /// The conversation history is maintained to provide context to ChatGPT,
    /// allowing for natural multi-turn conversations.
    private func sendMessage() {
        // Validate input is not empty (after trimming whitespace)
        guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        // Prevent multiple simultaneous requests
        guard !isLoading else { return }
        
        // Store the user's message text before clearing the input
        let userMessageText = inputText
        
        // Create message object for the user's input
        let newMessage = Message(
            text: userMessageText,
            isUser: true,
            timestamp: Date()
        )
        
        // Add user message to conversation with animation
        withAnimation {
            messages.append(newMessage)
        }
        
        // Clear input field and dismiss keyboard
        inputText = ""
        isInputFocused = false
        
        // Set loading state to show progress indicators
        isLoading = true
        
        // Convert message array to API format (role/content tuples)
        // This maintains full conversation context for ChatGPT
        let conversationHistory = messages.map { message in
            (role: message.isUser ? "user" : "assistant", content: message.text)
        }
        
        // Make async API call to ChatGPT
        Task {
            do {
                // Request response from ChatGPT with full conversation history
                let responseText = try await chatGPTService.sendMessage(messages: conversationHistory)
                
                // Update UI on main thread with the response
                await MainActor.run {
                    let response = Message(
                        text: responseText,
                        isUser: false,
                        timestamp: Date()
                    )
                    withAnimation {
                        messages.append(response)
                        isLoading = false
                    }
                }
            } catch {
                // Handle any errors that occurred during the API call
                await MainActor.run {
                    isLoading = false
                    
                    // Display error as a message in the chat
                    let errorMsg = Message(
                        text: "Error: \(error.localizedDescription)",
                        isUser: false,
                        timestamp: Date()
                    )
                    withAnimation {
                        messages.append(errorMsg)
                    }
                }
            }
        }
    }
    
    /// Clears all messages from the conversation
    /// Resets the chat to an empty state
    private func clearMessages() {
        withAnimation {
            messages.removeAll()
        }
    }
    
    /// Opens the settings window
    private func openSettings() {
        appState.showSettings = true
    }
}

// MARK: - Message Bubble Component

/// Individual message bubble component for displaying chat messages
/// 
/// Features:
/// - User messages: Right-aligned with blue background
/// - Assistant messages: Left-aligned with system background color
/// - Timestamp display below each message
/// - Proper spacing and alignment for readability
struct MessageBubble: View {
    /// The message to display
    let message: Message
    
    var body: some View {
        HStack {
            // Push user messages to the right
            if message.isUser {
                Spacer(minLength: 60)
            }
            
            // Message content and timestamp
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                // Message text with appropriate styling
                Text(message.text)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        // User messages: blue background with white text
                        // Assistant messages: system background with primary text
                        message.isUser
                            ? Color.blue
                            : Color(NSColor.controlBackgroundColor)
                    )
                    .foregroundStyle(
                        message.isUser
                            ? .white
                            : .primary
                    )
                    .cornerRadius(12)
                
                // Timestamp below message
                Text(message.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            // Push assistant messages to the left
            if !message.isUser {
                Spacer(minLength: 60)
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
