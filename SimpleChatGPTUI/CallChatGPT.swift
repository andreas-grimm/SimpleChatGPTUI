//
//  CallChatGPT.swift
//  SimpleChatGPTUI
//
//  This file contains the networking layer for communicating with OpenAI's API.
//  It includes:
//  - API request/response models (Codable structs for JSON encoding/decoding)
//  - ChatGPTService class (handles API calls using async/await)
//  - Error handling (custom error types with user-friendly messages)
//  - Legacy command-line functions (kept for reference, not used in SwiftUI app)
//
//  **Key Concepts:**
//  - Codable: Swift protocol for encoding/decoding JSON
//  - async/await: Modern Swift concurrency for network requests
//  - URLSession: Foundation framework for HTTP requests
//  - Error handling: Custom error types for better error messages
//

import Foundation

// MARK: - Constants

/// OpenAI API configuration constants
///
/// This enum contains static configuration values for the OpenAI API.
/// Using an enum (rather than a struct) prevents accidental instantiation
/// and makes it clear these are just constants, not instances.
///
/// **Why private enum?**
/// - `private` means it's only accessible within this file
/// - Prevents other files from accessing implementation details
/// - Encapsulates API configuration
private enum OpenAIConfig {
    /// Base URL for OpenAI's Chat Completions API endpoint
    ///
    /// This is the REST API endpoint for chat completions.
    /// The full URL structure: https://api.openai.com/v1/chat/completions
    static let apiURL = "https://api.openai.com/v1/chat/completions"
}

// MARK: - API Request/Response Models

/// Request model for OpenAI Chat Completions API
///
/// This struct represents the JSON request body sent to OpenAI's API.
/// It conforms to `Codable`, which allows automatic JSON encoding.
///
/// **Codable Protocol:**
/// `Codable` is a type alias for `Encodable & Decodable`. It enables:
/// - Automatic conversion to JSON (encoding)
/// - Automatic conversion from JSON (decoding)
/// - No manual JSON parsing needed
///
/// **JSON Structure:**
/// When encoded, this becomes JSON like:
/// ```json
/// {
///   "model": "gpt-3.5-turbo",
///   "messages": [
///     {"role": "user", "content": "Hello!"},
///     {"role": "assistant", "content": "Hi there!"}
///   ],
///   "temperature": 0.7
/// }
/// ```
///
/// **Usage:**
/// ```swift
/// let request = OpenAIRequest(
///     model: "gpt-3.5-turbo",
///     messages: [Message(role: "user", content: "Hello")],
///     temperature: 0.7
/// )
/// let jsonData = try JSONEncoder().encode(request)
/// ```
struct OpenAIRequest: Codable {
    /// The model identifier to use
    ///
    /// Examples:
    /// - "gpt-3.5-turbo": Fast and cost-effective
    /// - "gpt-4": More capable but slower and more expensive
    /// - "gpt-4-turbo": Latest model with improved performance
    let model: String
    
    /// Array of conversation messages in chronological order
    ///
    /// This maintains the full conversation history. Each message has:
    /// - `role`: "user" (from user), "assistant" (from ChatGPT), or "system" (system prompt)
    /// - `content`: The actual message text
    ///
    /// **Why send full history?**
    /// ChatGPT needs context to understand the conversation flow.
    /// Without history, each message would be treated independently.
    let messages: [Message]
    
    /// Temperature parameter (0.0-2.0) controlling response randomness
    ///
    /// This controls how "creative" or "deterministic" the responses are:
    /// - **0.0-0.5**: More focused, deterministic, consistent answers
    /// - **0.7**: Balanced (default) - good mix of creativity and consistency
    /// - **1.0-2.0**: More creative, varied, sometimes unpredictable
    ///
    /// **Example:**
    /// - Temperature 0.0: Always gives the same answer to the same question
    /// - Temperature 2.0: Gives very different answers each time
    let temperature: Double
    
    /// Individual message in the conversation
    ///
    /// This is a nested struct (struct inside a struct).
    /// It's nested because it's only used within OpenAIRequest.
    ///
    /// **Nested Struct Pattern:**
    /// - Keeps related types together
    /// - Prevents namespace pollution
    /// - Access as `OpenAIRequest.Message`
    struct Message: Codable {
        /// Role of the message sender
        ///
        /// Valid values:
        /// - "user": Message from the user
        /// - "assistant": Message from ChatGPT
        /// - "system": System-level instructions (optional, not used in this app)
        let role: String
        
        /// The actual text content of the message
        let content: String
    }
}

/// Response model for OpenAI Chat Completions API
/// Decodes the JSON response from the API
struct OpenAIResponse: Codable {
    /// Array of response choices (typically contains one choice)
    let choices: [Choice]
    
    /// A single response choice containing the assistant's message
    struct Choice: Codable {
        /// The assistant's message content
        let message: Message
        
        /// Message structure within the response
        struct Message: Codable {
            /// The text content of the assistant's response
            let content: String
        }
    }
}

/// Error response model from OpenAI API
/// Used when the API returns an error instead of a successful response
struct OpenAIError: Codable {
    /// Error details from the API
    let error: ErrorDetail
    
    /// Detailed error information
    struct ErrorDetail: Codable {
        /// Human-readable error message
        let message: String
        
        /// Error type identifier (optional)
        let type: String?
    }
}

// MARK: - ChatGPT Service

/// Service class for interacting with OpenAI's ChatGPT API
///
/// This class handles all communication with the OpenAI API. It uses:
/// - **Singleton Pattern**: Only one instance exists (`shared`)
/// - **async/await**: Modern Swift concurrency for network requests
/// - **SettingsManager**: Gets API key, model, and temperature from user settings
///
/// **Singleton Pattern Explained:**
/// A singleton ensures only one instance of a class exists. Benefits:
/// - Centralized API call management
/// - Consistent configuration
/// - Efficient resource usage
/// - Easy access from anywhere: `ChatGPTService.shared`
///
/// **Why a Service Class?**
/// Separates networking logic from UI code. This follows the "Separation of Concerns" principle:
/// - UI code (ContentView) handles user interaction
/// - Service code (ChatGPTService) handles API communication
/// - Makes code easier to test, maintain, and modify
///
/// **Thread Safety:**
/// - Network requests happen on background threads
/// - UI updates happen on the main thread (handled by caller)
/// - async/await handles thread switching automatically
class ChatGPTService {
    /// Shared singleton instance
    ///
    /// This is the only way to access ChatGPTService. Instead of creating
    /// new instances, always use `ChatGPTService.shared`.
    ///
    /// **Usage:**
    /// ```swift
    /// let service = ChatGPTService.shared
    /// let response = try await service.sendMessage(messages: [...])
    /// ```
    static let shared = ChatGPTService()
    
    /// Private initializer to enforce singleton pattern
    ///
    /// By making the initializer `private`, we prevent code from other files
    /// from creating new instances. This ensures only one instance exists.
    ///
    /// **How it works:**
    /// - `private init()` means only code in this file can create instances
    /// - Other files can only access `ChatGPTService.shared`
    /// - This guarantees singleton behavior
    private init() {}
    
    /// Sends a conversation to ChatGPT and returns the assistant's response
    /// - Parameter messages: Array of tuples containing role ("user" or "assistant") and content
    /// - Returns: The assistant's response text
    /// - Throws: `ChatGPTError` if the API call fails for any reason
    ///
    /// This method maintains conversation context by sending the entire message history,
    /// allowing ChatGPT to understand the full conversation flow.
    func sendMessage(messages: [(role: String, content: String)]) async throws -> String {
        // Get settings from SettingsManager
        let settings = SettingsManager.shared
        
        // Validate that API key is configured
        guard settings.isConfigured else {
            throw ChatGPTError.apiKeyMissing
        }
        
        // Convert tuple format to OpenAI's Message format
        let openAIMessages = messages.map { OpenAIRequest.Message(role: $0.role, content: $0.content) }
        
        // Make the API call with settings from SettingsManager
        return try await callOpenAIAsync(
            apiKey: settings.apiKey,
            messages: openAIMessages,
            model: settings.model,
            temperature: settings.temperature
        )
    }
    
    /// Internal method that performs the actual HTTP request to OpenAI's API
    ///
    /// This is a private method (only accessible within this class) that handles
    /// the low-level networking details. It's called by the public `sendMessage` method.
    ///
    /// **Method Signature Explained:**
    /// - `async`: This function can be suspended (waits for network response)
    /// - `throws`: This function can throw errors (network failures, API errors, etc.)
    /// - `-> String`: Returns the response text from ChatGPT
    ///
    /// **Error Handling Strategy:**
    /// 1. Network errors (connection issues) → User-friendly messages
    /// 2. HTTP errors (401, 404, 500, etc.) → Try to decode API error, fallback to status code
    /// 3. Decoding errors (malformed JSON) → Generic error message
    /// 4. Missing content → Specific error for empty responses
    ///
    /// **URLSession.shared Explained:**
    /// - `URLSession` is Apple's networking API (part of Foundation framework)
    /// - `.shared` is a pre-configured session for basic requests
    /// - `data(for:)` performs an HTTP request and returns Data and URLResponse
    ///
    /// - Parameters:
    ///   - apiKey: OpenAI API key for authentication (from SettingsManager)
    ///   - messages: Array of formatted messages for the API (conversation history)
    ///   - model: Model identifier to use (e.g., "gpt-3.5-turbo")
    ///   - temperature: Temperature setting (0.0-2.0) for response creativity
    /// - Returns: The response content string from ChatGPT
    /// - Throws: `ChatGPTError` with detailed, user-friendly error information
    private func callOpenAIAsync(
        apiKey: String,
        messages: [OpenAIRequest.Message],
        model: String,
        temperature: Double
    ) async throws -> String {
        // Step 1: Construct the API endpoint URL
        // `guard let` is Swift's way of safely unwrapping optionals
        // If URL creation fails (invalid string), throw an error
        guard let url = URL(string: OpenAIConfig.apiURL) else {
            throw ChatGPTError.networkError("Invalid API URL", underlyingError: NSError(domain: "ChatGPTService", code: -1))
        }
        
        // Step 2: Create and configure the HTTP request
        // `var` (not `let`) because we need to modify the request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"  // HTTP method: POST (we're sending data)
        
        // Set HTTP headers
        // Authorization header: Bearer token authentication (OpenAI's standard)
        // Format: "Bearer <api_key>"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        // Content-Type header: Tells server we're sending JSON
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Step 3: Build the request body with conversation history
        // This creates the JSON structure that OpenAI expects
        let requestBody = OpenAIRequest(
            model: model,
            messages: messages,
            temperature: temperature
        )
        
        // Step 4: Encode the request body to JSON
        // `JSONEncoder` converts our Swift struct to JSON Data
        // `try` is needed because encoding can fail (though it rarely does)
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        // Step 5: Perform the network request
        // `async throws` means this can suspend (wait) and can throw errors
        // The function pauses here until the network request completes
        let (data, response): (Data, URLResponse)
        do {
            // URLSession.shared.data(for:) performs the HTTP request
            // This is an async operation - it doesn't block the thread
            // The function suspends here, allowing other code to run
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let urlError as URLError {
            // Step 5a: Handle network-level errors
            // URLError covers connection issues (no internet, DNS failure, timeout, etc.)
            // We map technical error codes to user-friendly messages
            let errorMessage: String
            switch urlError.code {
            case .cannotFindHost:
                errorMessage = "Cannot find host 'api.openai.com'. Please check your internet connection and DNS settings."
            case .notConnectedToInternet:
                errorMessage = "No internet connection. Please check your network connection."
            case .timedOut:
                errorMessage = "Request timed out. Please try again."
            case .cannotConnectToHost:
                errorMessage = "Cannot connect to api.openai.com. Please check your firewall or proxy settings."
            case .networkConnectionLost:
                errorMessage = "Network connection lost. Please try again."
            default:
                // Fallback for unexpected error codes
                errorMessage = "Network error: \(urlError.localizedDescription) (Code: \(urlError.code.rawValue))"
            }
            // Throw our custom error type with user-friendly message
            throw ChatGPTError.networkError(errorMessage, underlyingError: urlError)
        } catch {
            // Step 5b: Catch any other unexpected errors
            // This is a catch-all for errors that aren't URLError
            throw ChatGPTError.networkError("Unexpected error: \(error.localizedDescription)", underlyingError: error)
        }
        
        // Step 6: Validate that we received an HTTP response
        // `response` is of type URLResponse, but we need HTTPURLResponse
        // to access status codes. `as?` safely casts it.
        guard let httpResponse = response as? HTTPURLResponse else {
            // If it's not an HTTP response, something went wrong
            throw ChatGPTError.invalidResponse
        }
        
        // Step 7: Check for HTTP error status codes
        // Status code 200 means success. Anything else is an error.
        guard httpResponse.statusCode == 200 else {
            // Step 7a: Try to decode API error response
            // OpenAI returns error details in JSON format
            // We try to decode it to get a specific error message
            if let errorResponse = try? JSONDecoder().decode(OpenAIError.self, from: data) {
                // Successfully decoded error - use the API's error message
                throw ChatGPTError.apiError(errorResponse.error.message)
            } else {
                // Step 7b: Fall back to generic HTTP error
                // If we can't decode the error, just show the status code
                // Common codes: 401 (unauthorized), 429 (rate limit), 500 (server error)
                throw ChatGPTError.httpError(httpResponse.statusCode)
            }
        }
        
        // Step 8: Decode the successful response
        // If we got here, status code is 200, so decode the JSON response
        // `try` is needed because JSON decoding can fail (malformed JSON)
        let openAIResponse = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        
        // Step 9: Extract the response content
        // The response has a nested structure: choices[0].message.content
        // `first` gets the first choice (usually there's only one)
        // `guard let` safely unwraps the optional
        guard let content = openAIResponse.choices.first?.message.content else {
            // If there's no content, something unexpected happened
            throw ChatGPTError.noResponseContent
        }
        
        // Step 10: Return the response text
        // This is what gets displayed in the chat UI
        return content
    }
}

// MARK: - Error Handling

/// Custom error types for ChatGPT API operations
///
/// This enum defines all possible errors that can occur during API operations.
/// It conforms to `LocalizedError`, which provides user-friendly error messages.
///
/// **Why Custom Error Types?**
/// - Better than generic NSError: More specific, type-safe
/// - User-friendly messages: Can provide helpful guidance
/// - Easy to handle: Switch statement can handle each case
/// - Debugging: Can include underlying errors for troubleshooting
///
/// **LocalizedError Protocol:**
/// Conforming to `LocalizedError` allows us to provide:
/// - `errorDescription`: Human-readable error message
/// - `failureReason`: Why the error occurred (optional)
/// - `recoverySuggestion`: How to fix it (optional)
///
/// **Error Categories:**
/// 1. **Configuration Errors**: Missing API key
/// 2. **Network Errors**: Connection issues, timeouts
/// 3. **HTTP Errors**: 401 (unauthorized), 429 (rate limit), 500 (server error)
/// 4. **API Errors**: Invalid request, model not found, etc.
/// 5. **Data Errors**: Invalid response format, missing content
enum ChatGPTError: LocalizedError {
    /// API key is missing or invalid
    case apiKeyMissing
    
    /// Server response was not a valid HTTP response
    case invalidResponse
    
    /// API returned an error (e.g., rate limit, invalid request)
    case apiError(String)
    
    /// HTTP error status code (e.g., 404, 500)
    case httpError(Int)
    
    /// Response was successful but contained no content
    case noResponseContent
    
    /// Network-level error (connection issues, DNS, etc.)
    case networkError(String, underlyingError: Error)
    
    /// Human-readable error description for display to users
    var errorDescription: String? {
        switch self {
        case .apiKeyMissing:
            return "OpenAI API key not found. Please set the OPENAI_API_KEY environment variable."
        case .invalidResponse:
            return "Invalid response from server."
        case .apiError(let message):
            return "API Error: \(message)"
        case .httpError(let code):
            return "HTTP Error: \(code)"
        case .noResponseContent:
            return "No response content received."
        case .networkError(let message, _):
            return message
        }
    }
    
    /// Access to the underlying error for debugging purposes
    var underlyingError: Error? {
        if case .networkError(_, let error) = self {
            return error
        }
        return nil
    }
}

// MARK: - Legacy Command-Line Functions (Unused in SwiftUI App)

/// Legacy function for command-line usage (not used in SwiftUI app)
/// Kept for reference but should be removed or moved to a separate CLI module
/// - Parameter prompt: The user's prompt text
func callChatGPT(prompt: String) {
    // Use settings from SettingsManager (entered key replaces default)
    let settings = SettingsManager.shared
    let model = settings.model
    let apiKey = settings.apiKey
    
    // Make API call
    callOpenAI(apiKey: apiKey, prompt: prompt, model: model)
}

/// Legacy synchronous API call function using completion handlers
/// This is the old implementation using semaphores and completion handlers.
/// The SwiftUI app uses `ChatGPTService.callOpenAIAsync` instead.
/// - Parameters:
///   - apiKey: OpenAI API key
///   - prompt: User's prompt text
///   - model: Model identifier
func callOpenAI(apiKey: String, prompt: String, model: String) {
    guard let url = URL(string: OpenAIConfig.apiURL) else {
        print("Error: Invalid API URL")
        exit(1)
    }
    
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    
    // Use temperature from SettingsManager
    let settings = SettingsManager.shared
    let requestBody = OpenAIRequest(
        model: model,
        messages: [OpenAIRequest.Message(role: "user", content: prompt)],
        temperature: settings.temperature
    )
    
    do {
        request.httpBody = try JSONEncoder().encode(requestBody)
    } catch {
        print("Error encoding request: \(error.localizedDescription)")
        exit(1)
    }
    
    // Use semaphore to make async call synchronous (blocking)
    let semaphore = DispatchSemaphore(value: 0)
    var responseData: Data?
    var responseError: Error?
    
    let task = URLSession.shared.dataTask(with: request) { data, response, error in
        defer { semaphore.signal() }
        
        if let error = error {
            responseError = error
            return
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            responseError = NSError(domain: "OpenAICli", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
            return
        }
        
        responseData = data
        
        if httpResponse.statusCode != 200 {
            if let data = data {
                if let errorResponse = try? JSONDecoder().decode(OpenAIError.self, from: data) {
                    print("Error: \(errorResponse.error.message)")
                } else {
                    print("Error: HTTP \(httpResponse.statusCode)")
                    if let responseString = String(data: data, encoding: .utf8) {
                        print("Response: \(responseString)")
                    }
                }
            } else {
                print("Error: HTTP \(httpResponse.statusCode)")
            }
            exit(1)
        }
    }
    
    task.resume()
    semaphore.wait()
    
    if let error = responseError {
        print("Error: \(error.localizedDescription)")
        exit(1)
    }
    
    guard let data = responseData else {
        print("Error: No data received")
        exit(1)
    }
    
    do {
        let openAIResponse = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        if let content = openAIResponse.choices.first?.message.content {
            print(content)
        } else {
            print("Error: No response content received")
            exit(1)
        }
    } catch {
        print("Error decoding response: \(error.localizedDescription)")
        if let responseString = String(data: data, encoding: .utf8) {
            print("Raw response: \(responseString)")
        }
        exit(1)
    }
}

// Note: main() is not called here as this is used in a SwiftUI app
// The old command-line functions above are kept for reference but use ChatGPTService for SwiftUI integration

