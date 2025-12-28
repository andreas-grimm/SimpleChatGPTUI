# SimpleChatGPTUI

A native macOS application built with SwiftUI that provides a clean, modern interface for interacting with OpenAI's ChatGPT API. The app follows Apple's Human Interface Guidelines and provides a seamless chat experience with conversation history management.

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
- **Conversation History**: Maintains full conversation context for context-aware responses
- **Real-time Updates**: Smooth animations and auto-scrolling for new messages
- **Error Handling**: Comprehensive error handling with user-friendly messages
- **Loading States**: Visual feedback during API requests
- **Multi-line Input**: Support for multi-line message input (1-5 lines)
- **Keyboard Shortcuts**: Enter key to send messages
- **App Sandbox**: Secure sandboxed environment with network permissions

## Architecture

The application follows a clean architecture pattern with clear separation of concerns:

- **Presentation Layer**: SwiftUI views (`ContentView`, `MessageBubble`)
- **Service Layer**: `ChatGPTService` singleton for API interactions
- **Data Models**: Codable structs for API requests/responses
- **Error Handling**: Custom `ChatGPTError` enum with detailed error messages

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

### API Key Setup

The API key is currently hardcoded in `CallChatGPT.swift` within the `OpenAIConfig` enum. For production use, consider:

1. **Environment Variable** (Recommended):
   - Set `OPENAI_API_KEY` in your environment
   - Modify `ChatGPTService` to read from environment

2. **Keychain Storage** (Most Secure):
   - Store API key in macOS Keychain
   - Retrieve at runtime

3. **Configuration File**:
   - Store in a secure, git-ignored configuration file

### App Sandbox Configuration

The app requires network permissions. The entitlements file (`SimpleChatGPTUI.entitlements`) includes:

- `com.apple.security.app-sandbox`: App sandbox enabled
- `com.apple.security.network.client`: Outbound network connections
- `com.apple.security.files.user-selected.read-only`: Read-only file access

## Usage

1. **Launch the Application**: Open `SimpleChatGPTUI.app`

2. **Start a Conversation**: 
   - Type your message in the input field at the bottom
   - Press Enter or click the send button

3. **View Responses**: 
   - ChatGPT responses appear on the left side
   - Your messages appear on the right side
   - Messages auto-scroll to show the latest

4. **Clear Conversation**: 
   - Click the trash icon in the header to clear all messages

## Project Structure

```
SimpleChatGPTUI/
├── SimpleChatGPTUI/
│   ├── SimpleChatGPTUIApp.swift    # App entry point
│   ├── ContentView.swift            # Main chat interface
│   ├── CallChatGPT.swift            # API service and models
│   ├── SimpleChatGPTUI.entitlements # App sandbox permissions
│   └── Assets.xcassets/             # App icons and assets
├── SimpleChatGPTUI.xcodeproj/       # Xcode project file
└── README.md                         # This file
```

### File Descriptions

#### `SimpleChatGPTUIApp.swift`
- Application entry point using `@main`
- Configures window size and style
- Initializes the main `ContentView`

#### `ContentView.swift`
- Main chat interface view
- Manages message state and UI updates
- Handles user input and API interactions
- Contains `Message` model and `MessageBubble` component

#### `CallChatGPT.swift`
- `ChatGPTService`: Singleton service for API calls
- `OpenAIRequest/Response`: API request/response models
- `ChatGPTError`: Custom error types
- `OpenAIConfig`: Configuration constants

## Architecture Diagrams

### Message Flow Diagram

The following diagram illustrates the flow of a message from user input to ChatGPT response:

```mermaid
sequenceDiagram
    participant User
    participant ContentView
    participant ChatGPTService
    participant OpenAI API
    
    User->>ContentView: Types message & clicks send
    ContentView->>ContentView: Validate input
    ContentView->>ContentView: Add user message to UI
    ContentView->>ContentView: Set isLoading = true
    ContentView->>ContentView: Convert messages to API format
    ContentView->>ChatGPTService: sendMessage(messages)
    
    ChatGPTService->>ChatGPTService: Map to OpenAI format
    ChatGPTService->>ChatGPTService: Build HTTP request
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
    }
    
    class ContentView {
        -messages: [Message]
        -inputText: String
        -isLoading: Bool
        -chatGPTService: ChatGPTService
        +sendMessage()
        +clearMessages()
        -headerView: some View
        -messagesView: some View
        -inputView: some View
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
        -callOpenAIAsync(apiKey, messages, model) String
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
        +defaultModel: String
        +defaultTemperature: Double
        +apiKey: String
    }
    
    SimpleChatGPTUIApp --> ContentView : creates
    ContentView --> Message : contains
    ContentView --> MessageBubble : uses
    ContentView --> ChatGPTService : uses
    ChatGPTService --> OpenAIRequest : creates
    ChatGPTService --> OpenAIResponse : decodes
    ChatGPTService --> ChatGPTError : throws
    ChatGPTService --> OpenAIConfig : uses
    MessageBubble --> Message : displays
```

### Component Architecture Diagram

This diagram shows the UI component hierarchy:

```mermaid
graph TD
    A[SimpleChatGPTUIApp] --> B[ContentView]
    B --> C[HeaderView]
    B --> D[MessagesView]
    B --> E[InputView]
    
    C --> C1[App Icon]
    C --> C2[Title Text]
    C --> C3[Clear Button]
    
    D --> D1[ScrollView]
    D1 --> D2[LazyVStack]
    D2 --> D3[EmptyStateView]
    D2 --> D4[MessageBubble]
    D2 --> D5[LoadingIndicator]
    
    D4 --> D4A[Message Text]
    D4 --> D4B[Timestamp]
    
    E --> E1[TextField]
    E --> E2[Send Button]
    
    style A fill:#e1f5ff
    style B fill:#b3e5fc
    style C fill:#81d4fa
    style D fill:#81d4fa
    style E fill:#81d4fa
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

Sends a conversation to ChatGPT and returns the assistant's response.

**Parameters:**
- `messages`: Array of tuples containing `(role: String, content: String)`
  - `role`: Either `"user"` or `"assistant"`
  - `content`: The message text

**Returns:**
- `String`: The assistant's response text

**Throws:**
- `ChatGPTError`: Various error types (see Error Handling section)

**Example:**
```swift
let messages = [
    (role: "user", content: "Hello, how are you?")
]
let response = try await ChatGPTService.shared.sendMessage(messages: messages)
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

1. **API Key Storage**: Currently hardcoded - should be moved to secure storage
2. **App Sandbox**: Enabled with minimal required permissions
3. **Network Security**: Uses HTTPS for all API communications
4. **Input Validation**: User input is validated before sending

## Future Enhancements

- [ ] Secure API key storage (Keychain)
- [ ] Conversation export/import
- [ ] Multiple conversation threads
- [ ] Model selection UI
- [ ] Temperature adjustment
- [ ] Markdown rendering in messages
- [ ] Copy message functionality
- [ ] Search conversation history

## License

[Add your license here]

## Contributing

[Add contribution guidelines here]

## Support

For issues and questions, please [open an issue](link-to-issues) or contact the maintainers.

---

**Built with SwiftUI for macOS** | Following Apple's Human Interface Guidelines

