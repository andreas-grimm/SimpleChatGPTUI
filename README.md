# SimpleChatGPTUI

> **Note**: This project is vibe coded - built with passion, following intuition, and refined through iteration. The code prioritizes clarity, maintainability, and developer experience.

A native macOS application built with SwiftUI that provides a clean, modern interface for interacting with OpenAI's ChatGPT API. The app follows Apple's Human Interface Guidelines and provides a seamless chat experience with conversation history management, customizable settings, and local storage of preferences.

## Table of Contents

- [Features](#features)
- [Architecture](#architecture)
- [Installation](#installation)
- [Configuration](#configuration)
- [Usage](#usage)
- [Project Structure](#project-structure)
- [Architecture Diagrams](#architecture-diagrams)
- [API Reference](#api-reference)
- [Error Handling](#error-handling)
- [Development](#development)

## Features

- **Native macOS UI**: Built with SwiftUI following Apple's design principles
- **Settings Management**: Built-in settings window (⌘,) to configure API key, model, and temperature
- **Local Storage**: Settings automatically saved to UserDefaults and persist between sessions
- **Conversation History**: Maintains full conversation context for context-aware responses
- **Real-time Updates**: Smooth animations and auto-scrolling for new messages
- **Error Handling**: Comprehensive error handling with user-friendly messages
- **Loading States**: Visual feedback during API requests
- **Multi-line Input**: Support for multi-line message input (1-5 lines)
- **Keyboard Shortcuts**: Enter key to send messages, ⌘, to open settings
- **Model Selection**: Support for any OpenAI model (gpt-3.5-turbo, gpt-4, gpt-4-turbo, etc.)
- **Temperature Control**: Adjustable temperature slider (0.0-2.0) for response creativity
- **App Sandbox**: Secure sandboxed environment with network permissions

## Architecture

The application follows a clean architecture pattern with clear separation of concerns:

- **Presentation Layer**: SwiftUI views (`ContentView`, `MessageBubble`, `SettingsView`)
- **Service Layer**: `ChatGPTService` singleton for API interactions
- **Settings Layer**: `SettingsManager` singleton for persistent configuration management
- **Data Models**: Codable structs for API requests/responses
- **Error Handling**: Custom `ChatGPTError` enum with detailed error messages
- **State Management**: `@Observable` for settings, `@State` for local UI state

## Installation

### Prerequisites

- macOS 13.0 or later
- Xcode 15.0 or later
- Swift 5.9 or later
- OpenAI API key

### Building from Source

1. Clone the repository:
```bash
git clone <repository-url>
cd SimpleChatGPTUI
```

2. Open the project in Xcode:
```bash
open SimpleChatGPTUI.xcodeproj
```

3. Build and run the project (⌘R)

## Configuration

### Settings Window

The app includes a built-in settings window where you can configure all API parameters:

1. **Open Settings**:
   - Menu: `SimpleChatGPTUI` → `Settings...` (or press ⌘,)
   - UI: Click the gear icon (⚙️) in the header

2. **Configure Settings**:
   - **API Key**: Enter your OpenAI API key (with show/hide toggle for security)
   - **Model**: Select the model to use (e.g., `gpt-3.5-turbo`, `gpt-4`, `gpt-4-turbo`)
   - **Temperature**: Adjust the slider (0.0-2.0) to control response creativity
     - Lower values (0.0-0.5): More focused and deterministic
     - Medium (0.7): Balanced (default)
     - Higher (1.0-2.0): More creative and varied

3. **Settings Persistence**:
   - All settings are automatically saved to UserDefaults
   - Settings persist between app launches
   - No manual save required - changes are immediate

### Supported Models

The app supports any OpenAI chat model. Common options include:

- **gpt-3.5-turbo**: Fast, cost-effective, good for most tasks (default)
- **gpt-4**: More capable, better reasoning, slower and more expensive
- **gpt-4-turbo**: Latest model with improved performance
- **gpt-4o**: Optimized version with better speed and cost

You can enter any valid model identifier in the settings. The app will use whatever model you specify.

### App Sandbox Configuration

The app requires network permissions. The entitlements file (`SimpleChatGPTUI.entitlements`) includes:

- `com.apple.security.app-sandbox`: App sandbox enabled
- `com.apple.security.network.client`: Outbound network connections
- `com.apple.security.files.user-selected.read-only`: Read-only file access

## Usage

1. **First Launch - Configure Settings**:
   - Open the app
   - Press ⌘, or click the gear icon (⚙️) to open settings
   - Enter your OpenAI API key
   - (Optional) Adjust model and temperature settings
   - Click "Done" to close settings

2. **Start a Conversation**: 
   - Type your message in the input field at the bottom
   - Press Enter or click the send button (arrow icon)

3. **View Responses**: 
   - ChatGPT responses appear on the left side (gray background)
   - Your messages appear on the right side (blue background)
   - Messages auto-scroll to show the latest
   - Each message shows a timestamp

4. **Manage Conversation**: 
   - **Clear**: Click the trash icon (🗑️) in the header to clear all messages
   - **Settings**: Click the gear icon (⚙️) to change API settings anytime

5. **Change Settings**:
   - Open settings (⌘, or gear icon)
   - Modify API key, model, or temperature
   - Changes take effect immediately for new messages
   - Click "Reset to Defaults" to restore default values

## Project Structure

```
SimpleChatGPTUI/
├── SimpleChatGPTUI/
│   ├── SimpleChatGPTUIApp.swift    # App entry point and menu commands
│   ├── ContentView.swift            # Main chat interface
│   ├── CallChatGPT.swift            # API service and models
│   ├── SettingsManager.swift        # Settings persistence and management
│   ├── SettingsView.swift           # Settings UI window
│   ├── SimpleChatGPTUI.entitlements # App sandbox permissions
│   └── Assets.xcassets/             # App icons and assets
├── SimpleChatGPTUI.xcodeproj/       # Xcode project file
└── README.md                         # This file
```

### File Descriptions

#### `SimpleChatGPTUIApp.swift`
- Application entry point using `@main`
- Configures window size and style
- Manages settings sheet presentation
- Adds menu commands (Settings with ⌘, shortcut)
- Provides `AppState` for app-wide state management

#### `ContentView.swift`
- Main chat interface view
- Manages message state and UI updates
- Handles user input and API interactions
- Contains `Message` model and `MessageBubble` component
- Integrates with `SettingsManager` for API configuration

#### `CallChatGPT.swift`
- `ChatGPTService`: Singleton service for API calls using async/await
- `OpenAIRequest/Response`: API request/response models (Codable)
- `ChatGPTError`: Custom error types with user-friendly messages
- `OpenAIConfig`: API endpoint configuration constants
- Reads settings from `SettingsManager` (no hardcoded values)

#### `SettingsManager.swift`
- Singleton class for managing application settings
- Uses `@Observable` macro for SwiftUI integration
- Persists settings to UserDefaults automatically
- Provides validation and default values
- Manages API key, model, and temperature settings

#### `SettingsView.swift`
- Settings/preferences UI window
- Form-based interface with sections for each setting
- API key field with show/hide toggle
- Model text field for custom model selection
- Temperature slider with real-time value display
- Reset to defaults functionality

## Architecture Diagrams

### Message Flow Diagram

The following diagram illustrates the flow of a message from user input to ChatGPT response:

```mermaid
sequenceDiagram
    participant User
    participant ContentView
    participant SettingsManager
    participant ChatGPTService
    participant OpenAI API
    
    User->>ContentView: Types message & clicks send
    ContentView->>ContentView: Validate input
    ContentView->>ContentView: Add user message to UI
    ContentView->>ContentView: Set isLoading = true
    ContentView->>ContentView: Convert messages to API format
    ContentView->>ChatGPTService: sendMessage(messages)
    
    ChatGPTService->>SettingsManager: Get settings (apiKey, model, temperature)
    SettingsManager-->>ChatGPTService: Return settings from UserDefaults
    ChatGPTService->>ChatGPTService: Validate API key configured
    ChatGPTService->>ChatGPTService: Map to OpenAI format
    ChatGPTService->>ChatGPTService: Build HTTP request with settings
    ChatGPTService->>OpenAI API: POST /v1/chat/completions
    
    alt Success
        OpenAI API-->>ChatGPTService: 200 OK + JSON response
        ChatGPTService->>ChatGPTService: Decode response
        ChatGPTService-->>ContentView: Return response text
        ContentView->>ContentView: Add assistant message
        ContentView->>ContentView: Set isLoading = false
        ContentView->>User: Display response
    else Error
        OpenAI API-->>ChatGPTService: Error response
        ChatGPTService->>ChatGPTService: Map to ChatGPTError
        ChatGPTService-->>ContentView: Throw error
        ContentView->>ContentView: Display error message
        ContentView->>ContentView: Set isLoading = false
    end
```

### Object/Class Diagram

This diagram shows the relationships between classes and structs:

```mermaid
classDiagram
    class SimpleChatGPTUIApp {
        +body: some Scene
        -appState: AppState
    }
    
    class AppState {
        +showSettings: Bool
    }
    
    class ContentView {
        -messages: [Message]
        -inputText: String
        -isLoading: Bool
        -chatGPTService: ChatGPTService
        -appState: AppState
        +sendMessage()
        +clearMessages()
        +openSettings()
        -headerView: some View
        -messagesView: some View
        -inputView: some View
    }
    
    class SettingsView {
        -settings: SettingsManager
        -showApiKey: Bool
        +body: some View
        -headerView: some View
        -footerView: some View
    }
    
    class SettingsManager {
        +shared: SettingsManager
        +apiKey: String
        +model: String
        +temperature: Double
        +isConfigured: Bool
        +resetToDefaults()
    }
    
    class Message {
        +id: UUID
        +text: String
        +isUser: Bool
        +timestamp: Date
    }
    
    class MessageBubble {
        -message: Message
        +body: some View
    }
    
    class ChatGPTService {
        +shared: ChatGPTService
        +sendMessage(messages) String
        -callOpenAIAsync(apiKey, messages, model, temperature) String
    }
    
    class OpenAIRequest {
        +model: String
        +messages: [Message]
        +temperature: Double
        +Message: struct
    }
    
    class OpenAIResponse {
        +choices: [Choice]
        +Choice: struct
    }
    
    class ChatGPTError {
        <<enumeration>>
        +apiKeyMissing
        +invalidResponse
        +apiError(String)
        +httpError(Int)
        +noResponseContent
        +networkError(String, Error)
        +errorDescription: String?
    }
    
    class OpenAIConfig {
        <<enumeration>>
        +apiURL: String
    }
    
    SimpleChatGPTUIApp --> ContentView : creates
    SimpleChatGPTUIApp --> AppState : creates
    SimpleChatGPTUIApp --> SettingsView : presents
    ContentView --> Message : contains
    ContentView --> MessageBubble : uses
    ContentView --> ChatGPTService : uses
    ContentView --> AppState : observes
    SettingsView --> SettingsManager : binds
    ChatGPTService --> SettingsManager : reads
    ChatGPTService --> OpenAIRequest : creates
    ChatGPTService --> OpenAIResponse : decodes
    ChatGPTService --> ChatGPTError : throws
    ChatGPTService --> OpenAIConfig : uses
    MessageBubble --> Message : displays
    SettingsManager ..> UserDefaults : persists to
```

### Component Architecture Diagram

This diagram shows the UI component hierarchy:

```mermaid
graph TD
    A[SimpleChatGPTUIApp] --> B[ContentView]
    A --> S[SettingsView]
    
    B --> C[HeaderView]
    B --> D[MessagesView]
    B --> E[InputView]
    
    C --> C1[App Icon]
    C --> C2[Title Text]
    C --> C3[Settings Button]
    C --> C4[Clear Button]
    
    D --> D1[ScrollView]
    D1 --> D2[LazyVStack]
    D2 --> D3[EmptyStateView]
    D2 --> D4[MessageBubble]
    D2 --> D5[LoadingIndicator]
    
    D4 --> D4A[Message Text]
    D4 --> D4B[Timestamp]
    
    E --> E1[TextField]
    E --> E2[Send Button]
    
    S --> S1[Header]
    S --> S2[Form]
    S --> S3[Footer]
    
    S2 --> S2A[API Key Section]
    S2 --> S2B[Model Section]
    S2 --> S2C[Temperature Section]
    
    S2A --> S2A1[TextField/SecureField]
    S2A --> S2A2[Show/Hide Toggle]
    
    S2B --> S2B1[Model TextField]
    
    S2C --> S2C1[Temperature Slider]
    S2C --> S2C2[Value Display]
    
    S3 --> S3A[Reset Button]
    S3 --> S3B[Done Button]
    
    style A fill:#e1f5ff
    style B fill:#b3e5fc
    style S fill:#fff9c4
    style C fill:#81d4fa
    style D fill:#81d4fa
    style E fill:#81d4fa
    style S2 fill:#ffe0b2
```

### Data Flow Diagram

This diagram illustrates how data flows through the application:

```mermaid
flowchart TD
    Start([User Input]) --> Validate{Input Valid?}
    Validate -->|No| End1([Return])
    Validate -->|Yes| CreateMsg[Create Message Object]
    CreateMsg --> AddUI[Add to UI Messages Array]
    AddUI --> ClearInput[Clear Input Field]
    ClearInput --> SetLoading[Set isLoading = true]
    SetLoading --> Convert[Convert to API Format]
    Convert --> API[Call ChatGPTService.sendMessage]
    
    API --> BuildReq[Build HTTP Request]
    BuildReq --> Encode[Encode JSON Body]
    Encode --> Send[Send to OpenAI API]
    
    Send --> Check{Response OK?}
    Check -->|Error| HandleError[Handle Error]
    Check -->|Success| Decode[Decode Response]
    
    Decode --> Extract[Extract Content]
    Extract --> CreateResp[Create Response Message]
    CreateResp --> AddResp[Add to UI Messages]
    AddResp --> SetDone[Set isLoading = false]
    SetDone --> End2([Display Response])
    
    HandleError --> CreateErr[Create Error Message]
    CreateErr --> AddErr[Add to UI Messages]
    AddErr --> SetDone
    
    style Start fill:#c8e6c9
    style End1 fill:#ffcdd2
    style End2 fill:#c8e6c9
    style Check fill:#fff9c4
    style API fill:#bbdefb
```

## API Reference

### ChatGPTService

#### `sendMessage(messages:) async throws -> String`

Sends a conversation to ChatGPT and returns the assistant's response. Automatically retrieves API key, model, and temperature from `SettingsManager`.

**Parameters:**
- `messages`: Array of tuples containing `(role: String, content: String)`
  - `role`: Either `"user"` or `"assistant"`
  - `content`: The message text

**Returns:**
- `String`: The assistant's response text

**Throws:**
- `ChatGPTError.apiKeyMissing`: If API key is not configured in settings
- `ChatGPTError`: Various other error types (see Error Handling section)

**Example:**
```swift
let messages = [
    (role: "user", content: "Hello, how are you?")
]
let response = try await ChatGPTService.shared.sendMessage(messages: messages)
```

### SettingsManager

#### `shared: SettingsManager`
Singleton instance for accessing settings.

#### Properties

- `apiKey: String` - OpenAI API key (automatically saved to UserDefaults)
- `model: String` - Model identifier (default: "gpt-3.5-turbo")
- `temperature: Double` - Temperature setting (default: 0.7)

#### Methods

- `isConfigured: Bool` - Returns `true` if API key is set
- `resetToDefaults()` - Resets all settings to default values

**Example:**
```swift
let settings = SettingsManager.shared
settings.apiKey = "sk-..."
settings.model = "gpt-4"
settings.temperature = 0.9

if settings.isConfigured {
    // Ready to make API calls
}
```

### Models

#### `Message`
Represents a chat message in the UI.

```swift
struct Message: Identifiable {
    let id: UUID
    let text: String
    let isUser: Bool
    let timestamp: Date
}
```

#### `OpenAIRequest`
Request model for the OpenAI API.

```swift
struct OpenAIRequest: Codable {
    let model: String
    let messages: [Message]
    let temperature: Double
}
```

### Supported OpenAI Models

The app supports any OpenAI chat completion model. Common models include:

| Model | Description | Use Case |
|-------|-------------|----------|
| `gpt-3.5-turbo` | Fast, cost-effective | General purpose, quick responses (default) |
| `gpt-4` | More capable, better reasoning | Complex tasks, better accuracy |
| `gpt-4-turbo` | Latest GPT-4 variant | Improved performance over GPT-4 |
| `gpt-4o` | Optimized version | Better speed and cost efficiency |
| `gpt-4o-mini` | Smaller, faster | Quick tasks, lower cost |

You can enter any valid model identifier in the settings. The model name is sent directly to the OpenAI API, so any model they support will work.

## Error Handling

The application uses a custom `ChatGPTError` enum to provide detailed error information:

### Error Types

- **`apiKeyMissing`**: API key not found
- **`invalidResponse`**: Invalid HTTP response received
- **`apiError(String)`**: API returned an error (e.g., rate limit)
- **`httpError(Int)`**: HTTP error status code
- **`noResponseContent`**: Response successful but no content
- **`networkError(String, Error)`**: Network-level errors (DNS, connection, etc.)

### Error Display

Errors are displayed as messages in the chat interface, allowing users to see what went wrong without disrupting the conversation flow.

### Network Error Mapping

The service maps common `URLError` codes to user-friendly messages:

- `.cannotFindHost` → "Cannot find host 'api.openai.com'..."
- `.notConnectedToInternet` → "No internet connection..."
- `.timedOut` → "Request timed out..."
- `.cannotConnectToHost` → "Cannot connect to api.openai.com..."
- `.networkConnectionLost` → "Network connection lost..."

## Development

### Building

```bash
# Build for Debug
xcodebuild -project SimpleChatGPTUI.xcodeproj -scheme SimpleChatGPTUI -configuration Debug

# Build for Release
xcodebuild -project SimpleChatGPTUI.xcodeproj -scheme SimpleChatGPTUI -configuration Release
```

### Code Style

The project follows Swift API Design Guidelines and uses:
- Clear, descriptive naming
- Comprehensive documentation comments
- MARK comments for code organization
- Consistent formatting

### Testing

To test the application:

1. Ensure you have a valid OpenAI API key
2. Run the app in Xcode
3. Send test messages to verify API connectivity
4. Test error scenarios (e.g., invalid API key, network issues)

## Security Considerations

1. **API Key Storage**: Stored locally in UserDefaults (macOS preferences)
   - Keys are stored in: `~/Library/Preferences/com.yourcompany.SimpleChatGPTUI.plist`
   - Consider using Keychain for production apps (see Future Enhancements)
2. **App Sandbox**: Enabled with minimal required permissions
3. **Network Security**: Uses HTTPS for all API communications
4. **Input Validation**: User input is validated before sending
5. **API Key Visibility**: Settings include show/hide toggle to protect sensitive keys

## Future Enhancements

- [x] Settings window with API key, model, and temperature configuration
- [x] Local storage of settings (UserDefaults)
- [x] Support for any OpenAI model
- [ ] Secure API key storage (Keychain instead of UserDefaults)
- [ ] Conversation export/import
- [ ] Multiple conversation threads
- [ ] Model dropdown/picker UI (instead of text field)
- [ ] Markdown rendering in messages
- [ ] Copy message functionality
- [ ] Search conversation history
- [ ] Conversation history persistence (save conversations between sessions)
- [ ] Dark mode optimizations
- [ ] Keyboard shortcuts for common actions

## License

[Add your license here]

## Contributing

[Add contribution guidelines here]

## Support

For issues and questions, please [open an issue](link-to-issues) or contact the maintainers.

---

**Built with SwiftUI for macOS** | Following Apple's Human Interface Guidelines

