//
//  ContentView.swift
//  SimpleChatGPTUI
//
//  Created by Andreas Grimm on 28.12.2025.
//
//  This file contains the main chat interface view and message display components.
//  It handles user input, message display, and coordinates with ChatGPTService
//  to send and receive messages from the OpenAI API.
//

import SwiftUI

// MARK: - Message Model

/// Represents a single message in the chat conversation
///
/// This struct models a chat message with all necessary information for display
/// and API communication. It conforms to `Identifiable`, which is required for
/// use in SwiftUI's `ForEach` loops.
///
/// **Why Identifiable?**
/// SwiftUI's `ForEach` needs a way to uniquely identify each item in a collection
/// to efficiently update the UI when items are added, removed, or changed.
/// The `id` property provides this unique identifier.
///
/// **Usage Example:**
/// ```swift
/// let message = Message(
///     text: "Hello, ChatGPT!",
///     isUser: true,
///     timestamp: Date()
/// )
/// ```
struct Message: Identifiable {
    /// Unique identifier for the message
    ///
    /// UUID (Universally Unique Identifier) ensures each message has a unique ID.
    /// SwiftUI uses this to track which views correspond to which data items,
    /// enabling efficient UI updates when the message array changes.
    let id = UUID()
    
    /// The text content of the message
    /// This is what the user typed or what ChatGPT responded with
    let text: String
    
    /// Whether this message was sent by the user
    ///
    /// - `true`: Message was sent by the user (displays on the right, blue background)
    /// - `false`: Message was received from ChatGPT (displays on the left, gray background)
    let isUser: Bool
    
    /// Timestamp when the message was created
    ///
    /// Used to display when the message was sent/received.
    /// The `Date` type represents a point in time and can be formatted for display.
    let timestamp: Date
}

// MARK: - Main Content View

/// Main chat interface view following Apple's Human Interface Guidelines
///
/// This is the primary view of the application. It provides:
/// - A chat interface for conversing with ChatGPT
/// - Message history display with auto-scrolling
/// - Input field with send button
/// - Loading indicators during API requests
/// - Settings and clear buttons in the header
///
/// **SwiftUI View Lifecycle:**
/// 1. View is created and `body` is computed
/// 2. SwiftUI renders the view hierarchy
/// 3. When `@State` properties change, `body` is recomputed
/// 4. SwiftUI efficiently updates only the changed parts
///
/// **State Management:**
/// This view uses `@State` for local UI state and `@EnvironmentObject` for
/// shared app state. State changes trigger automatic UI updates.
struct ContentView: View {
    // MARK: - State Properties
    
    /// Array of all messages in the current conversation
    ///
    /// `@State` means this property is owned by this view. When it changes:
    /// - SwiftUI automatically recomputes the view's body
    /// - The UI updates to reflect the new messages
    /// - The scroll view automatically scrolls to show new messages
    ///
    /// **Why @State?**
    /// - This data is specific to this view
    /// - It needs to persist across view updates
    /// - Changes should trigger UI updates
    ///
    /// **Initial Value:**
    /// Empty array `[]` means no messages when the app starts
    @State private var messages: [Message] = []
    
    /// Current text in the input field
    ///
    /// This is bound to the TextField using `$inputText` (two-way binding).
    /// When the user types, this updates. When we clear it programmatically,
    /// the TextField clears too.
    ///
    /// **Two-way Binding (`$`):**
    /// - `inputText` reads the value
    /// - `$inputText` creates a binding that allows both reading and writing
    @State private var inputText: String = ""
    
    /// Focus state for the input field
    ///
    /// `@FocusState` is a special property wrapper that tracks which view
    /// currently has keyboard focus. We use it to:
    /// - Dismiss the keyboard after sending a message
    /// - Control focus programmatically
    ///
    /// **Usage:**
    /// - `.focused($isInputFocused)` binds this to the TextField
    /// - Setting `isInputFocused = false` dismisses the keyboard
    @FocusState private var isInputFocused: Bool
    
    /// Whether an API request is currently in progress
    ///
    /// This boolean tracks the loading state:
    /// - `true`: API call in progress (show spinner, disable input)
    /// - `false`: No API call (enable input, hide spinner)
    ///
    /// **Why track this?**
    /// - Prevents sending multiple messages simultaneously
    /// - Provides visual feedback to the user
    /// - Disables UI elements during loading
    @State private var isLoading: Bool = false
    
    // MARK: - Dependencies
    
    /// Shared instance of the ChatGPT service for making API calls
    ///
    /// `ChatGPTService.shared` is a singleton - a single instance shared
    /// across the entire app. This ensures:
    /// - Only one service instance exists
    /// - Consistent API configuration
    /// - Efficient resource usage
    ///
    /// **Why singleton?**
    /// - No need for multiple service instances
    /// - Centralized API call management
    /// - Easy access from anywhere in the app
    private let chatGPTService = ChatGPTService.shared
    
    /// Environment object for app state (settings window)
    ///
    /// `@EnvironmentObject` retrieves an object that was injected via
    /// `.environmentObject()` in a parent view (SimpleChatGPTUIApp).
    ///
    /// **Why @EnvironmentObject?**
    /// - Allows ContentView to open the settings window
    /// - No need to pass AppState through multiple view layers
    /// - Clean separation of concerns
    ///
    /// **Access Pattern:**
    /// - Parent (App) creates and injects: `.environmentObject(appState)`
    /// - Child (ContentView) receives: `@EnvironmentObject var appState`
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
    ///
    /// This view displays all messages in a scrollable container with automatic
    /// scrolling to the latest message. It uses several advanced SwiftUI features:
    ///
    /// **Key Features:**
    /// - `ScrollViewReader`: Allows programmatic scrolling to specific items
    /// - `LazyVStack`: Efficiently renders only visible messages (performance optimization)
    /// - `ForEach`: Iterates over messages array to create MessageBubble views
    /// - `onChange`: Reacts to state changes to trigger auto-scroll
    ///
    /// **Why LazyVStack?**
    /// - Only creates views for messages currently visible on screen
    /// - Improves performance with large conversation histories
    /// - Reduces memory usage
    ///
    /// **Auto-scroll Logic:**
    /// - When `messages.count` changes (new message added), scroll to the last message
    /// - When `isLoading` becomes true, scroll to the loading indicator
    /// - Uses `proxy.scrollTo()` to programmatically control scroll position
    private var messagesView: some View {
        // ScrollViewReader provides a "proxy" object that allows us to control
        // the scroll position programmatically. We use it to auto-scroll to new messages.
        ScrollViewReader { proxy in
            // ScrollView creates a scrollable container
            ScrollView {
                // LazyVStack only creates views for items currently visible
                // This is more efficient than VStack for long lists
                LazyVStack(alignment: .leading, spacing: 12) {
                    // Conditional rendering: Show empty state or messages
                    // Only show empty state if there are no messages AND not loading
                    if messages.isEmpty && !isLoading {
                        emptyStateView
                    } else {
                        // ForEach iterates over the messages array
                        // Each message creates a MessageBubble view
                        // The `id` parameter helps SwiftUI track which view is which
                        ForEach(messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)  // Required for ScrollViewReader to find this view
                        }
                        
                        // Show loading indicator while waiting for API response
                        // This appears at the bottom while ChatGPT is "thinking"
                        if isLoading {
                            HStack {
                                ProgressView()  // Spinning progress indicator
                                    .scaleEffect(0.8)  // Make it slightly smaller
                                Text("Thinking...")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Spacer(minLength: 60)  // Push content to the left
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .id("loading")  // ID for ScrollViewReader to find this view
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color(NSColor.textBackgroundColor))
            // .onChange modifier watches for changes to messages.count
            // When a new message is added, automatically scroll to show it
            .onChange(of: messages.count) { _, _ in
                // Get the last message in the array
                if let lastMessage = messages.last {
                    // Animate the scroll for smooth user experience
                    withAnimation {
                        // Scroll to the message with the given ID
                        // .bottom anchor means position it at the bottom of the scroll view
                        proxy.scrollTo(lastMessage.id, anchor: .bottom)
                    }
                }
            }
            // .onChange also watches for changes to isLoading
            // When loading starts, scroll to show the loading indicator
            .onChange(of: isLoading) { _, newValue in
                if newValue {
                    withAnimation {
                        // Scroll to the loading indicator (identified by "loading" ID)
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
    /// This is the core function that handles the message sending flow:
    /// 1. **Validation**: Ensures input is not empty and no request is in progress
    /// 2. **UI Update**: Adds user's message to the conversation immediately
    /// 3. **API Call**: Makes an asynchronous network request to ChatGPT
    /// 4. **Response Handling**: Updates UI with response or error message
    ///
    /// **Async/Await Pattern:**
    /// This function uses Swift's modern concurrency features:
    /// - `Task { }`: Creates an asynchronous task that runs concurrently
    /// - `await`: Waits for the async operation to complete without blocking the UI
    /// - `MainActor.run`: Ensures UI updates happen on the main thread
    ///
    /// **Why async/await?**
    /// - Network requests take time (seconds)
    /// - Blocking the UI thread would freeze the app
    /// - Async/await allows the UI to remain responsive during the request
    ///
    /// **Thread Safety:**
    /// - Network call happens on a background thread
    /// - UI updates must happen on the main thread (MainActor)
    /// - `await MainActor.run` ensures thread safety
    ///
    /// **Error Handling:**
    /// - Uses `do-catch` to handle errors gracefully
    /// - Displays error messages in the chat UI
    /// - Always resets `isLoading` state, even on error
    private func sendMessage() {
        // Step 1: Validate input
        // Trim whitespace and check if there's actual content
        // If empty, return early (don't send empty messages)
        guard !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        
        // Step 2: Prevent multiple simultaneous requests
        // If already loading, ignore this call (prevents duplicate messages)
        guard !isLoading else { return }
        
        // Step 3: Store the message text before clearing the input field
        // We need to save it because we'll clear inputText immediately
        let userMessageText = inputText
        
        // Step 4: Create a Message object for the user's input
        // This will be added to the messages array and displayed in the UI
        let newMessage = Message(
            text: userMessageText,
            isUser: true,  // Mark as user message (displays on right, blue background)
            timestamp: Date()  // Record when the message was sent
        )
        
        // Step 5: Add user message to conversation with animation
        // `withAnimation` wraps the state change, causing SwiftUI to animate
        // the addition of the new message bubble
        withAnimation {
            messages.append(newMessage)
        }
        
        // Step 6: Clear input field and dismiss keyboard
        // This gives immediate feedback that the message was sent
        inputText = ""
        isInputFocused = false  // Dismisses the keyboard
        
        // Step 7: Set loading state
        // This shows the loading spinner and disables the send button
        isLoading = true
        
        // Step 8: Convert messages to API format
        // The API expects an array of (role, content) tuples
        // We map our Message structs to this format, maintaining full conversation history
        // This allows ChatGPT to understand the context of the conversation
        let conversationHistory = messages.map { message in
            // Convert isUser boolean to "user" or "assistant" string
            (role: message.isUser ? "user" : "assistant", content: message.text)
        }
        
        // Step 9: Make async API call
        // `Task { }` creates an asynchronous task that runs concurrently
        // This doesn't block the UI thread - the app remains responsive
        Task {
            do {
                // Step 9a: Request response from ChatGPT
                // `try await` means:
                // - `try`: This call can throw an error (network failure, API error, etc.)
                // - `await`: Wait for the async operation to complete
                // - The function suspends here until the API responds
                // - The UI thread is free to handle other events during this time
                let responseText = try await chatGPTService.sendMessage(messages: conversationHistory)
                
                // Step 9b: Update UI on main thread with the response
                // `MainActor.run` ensures this code runs on the main thread
                // UI updates MUST happen on the main thread in SwiftUI
                await MainActor.run {
                    // Create a Message object for ChatGPT's response
                    let response = Message(
                        text: responseText,
                        isUser: false,  // Mark as assistant message (displays on left)
                        timestamp: Date()
                    )
                    // Add response to messages array with animation
                    withAnimation {
                        messages.append(response)
                        isLoading = false  // Hide loading spinner
                    }
                }
            } catch {
                // Step 9c: Handle errors
                // If the API call fails (network error, API error, etc.), we catch it here
                await MainActor.run {
                    // Always reset loading state, even on error
                    isLoading = false
                    
                    // Create an error message to display in the chat
                    // This gives the user feedback about what went wrong
                    let errorMsg = Message(
                        text: "Error: \(error.localizedDescription)",
                        isUser: false,  // Display as assistant message (on left)
                        timestamp: Date()
                    )
                    // Add error message to chat with animation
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
/// This is a reusable view component that displays a single chat message.
/// It handles the visual styling and layout for both user and assistant messages.
///
/// **Design Pattern:**
/// This follows the SwiftUI component pattern - a small, focused view that
/// displays one piece of data. This makes the code:
/// - More modular and reusable
/// - Easier to test
/// - Easier to modify (change styling in one place)
///
/// **Layout Strategy:**
/// - User messages: Right-aligned with blue background (like iMessage)
/// - Assistant messages: Left-aligned with gray background
/// - Uses `Spacer` to push messages to the correct side
/// - Conditional alignment based on `message.isUser`
///
/// **Visual Design:**
/// - Rounded corners (12pt radius) for modern appearance
/// - Appropriate colors for contrast and readability
/// - Timestamp below each message for context
struct MessageBubble: View {
    /// The message data to display
    ///
    /// This is passed in when creating the view. Since it's a `let` constant,
    /// the message data cannot be changed after the view is created.
    /// This is good for performance - SwiftUI knows the view won't change
    /// unless a new MessageBubble is created with different data.
    let message: Message
    
    var body: some View {
        // HStack arranges children horizontally
        HStack {
            // Conditional Spacer: Only add spacer for user messages
            // This pushes user messages to the right side of the screen
            // minLength: 60 ensures at least 60 points of space
            if message.isUser {
                Spacer(minLength: 60)
            }
            
            // VStack arranges message text and timestamp vertically
            // Alignment is conditional:
            // - User messages: .trailing (right-aligned text)
            // - Assistant messages: .leading (left-aligned text)
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                // Message text with styling
                Text(message.text)
                    .padding(.horizontal, 12)  // Horizontal padding inside bubble
                    .padding(.vertical, 8)    // Vertical padding inside bubble
                    .background(
                        // Conditional background color:
                        // - User messages: Blue (like iMessage)
                        // - Assistant messages: System gray (native macOS look)
                        message.isUser
                            ? Color.blue
                            : Color(NSColor.controlBackgroundColor)
                    )
                    .foregroundStyle(
                        // Conditional text color:
                        // - User messages: White (for contrast on blue)
                        // - Assistant messages: Primary (system default, adapts to light/dark mode)
                        message.isUser
                            ? .white
                            : .primary
                    )
                    .cornerRadius(12)  // Rounded corners for modern appearance
                
                // Timestamp below message
                // .time style formats the Date as a time (e.g., "3:45 PM")
                Text(message.timestamp, style: .time)
                    .font(.caption2)  // Small font for secondary information
                    .foregroundStyle(.secondary)  // Muted color
            }
            
            // Conditional Spacer: Only add spacer for assistant messages
            // This pushes assistant messages to the left side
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
