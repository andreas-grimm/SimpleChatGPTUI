import Foundation

// MARK: - Constants

/// OpenAI API configuration constants
private enum OpenAIConfig {
    /// Base URL for OpenAI's Chat Completions API endpoint
    static let apiURL = "https://api.openai.com/v1/chat/completions"
    
    /// Default model to use for chat completions (gpt-3.5-turbo is cost-effective and fast)
    static let defaultModel = "gpt-3.5-turbo"
    
    /// Temperature setting for API requests (0.0-2.0, higher = more creative)
    static let defaultTemperature = 0.7
    
    /// API key for authenticating requests to OpenAI
    /// Note: In production, this should be stored securely (e.g., Keychain, environment variable)
    static let apiKey = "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"
}

// MARK: - API Request/Response Models

/// Request model for OpenAI Chat Completions API
/// Encodes the conversation history and parameters needed for the API call
struct OpenAIRequest: Codable {
    /// The model identifier to use (e.g., "gpt-3.5-turbo", "gpt-4")
    let model: String
    
    /// Array of conversation messages in chronological order
    /// Each message contains a role (user/assistant/system) and content
    let messages: [Message]
    
    /// Temperature parameter (0.0-2.0) controlling response randomness
    /// Lower values = more deterministic, higher values = more creative
    let temperature: Double
    
    /// Individual message in the conversation
    struct Message: Codable {
        /// Role of the message sender: "user", "assistant", or "system"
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
/// Provides async/await methods suitable for SwiftUI integration
/// Uses singleton pattern to ensure a single instance manages API calls
class ChatGPTService {
    /// Shared singleton instance
    static let shared = ChatGPTService()
    
    /// Private initializer to enforce singleton pattern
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
    /// - Parameters:
    ///   - apiKey: OpenAI API key for authentication
    ///   - messages: Array of formatted messages for the API
    ///   - model: Model identifier to use
    ///   - temperature: Temperature setting for the API request
    /// - Returns: The response content string
    /// - Throws: `ChatGPTError` with detailed error information
    ///
    /// This method handles:
    /// - Request construction with proper headers
    /// - Network error handling with user-friendly messages
    /// - HTTP status code validation
    /// - Response parsing and content extraction
    private func callOpenAIAsync(
        apiKey: String,
        messages: [OpenAIRequest.Message],
        model: String,
        temperature: Double
    ) async throws -> String {
        // Construct the API endpoint URL
        guard let url = URL(string: OpenAIConfig.apiURL) else {
            throw ChatGPTError.networkError("Invalid API URL", underlyingError: NSError(domain: "ChatGPTService", code: -1))
        }
        
        // Create and configure the HTTP request
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Build the request body with conversation history
        let requestBody = OpenAIRequest(
            model: model,
            messages: messages,
            temperature: temperature
        )
        
        // Encode the request body to JSON
        request.httpBody = try JSONEncoder().encode(requestBody)
        
        // Perform the network request with comprehensive error handling
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let urlError as URLError {
            // Map URL errors to user-friendly messages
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
                errorMessage = "Network error: \(urlError.localizedDescription) (Code: \(urlError.code.rawValue))"
            }
            throw ChatGPTError.networkError(errorMessage, underlyingError: urlError)
        } catch {
            // Catch any other unexpected errors
            throw ChatGPTError.networkError("Unexpected error: \(error.localizedDescription)", underlyingError: error)
        }
        
        // Validate that we received an HTTP response
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ChatGPTError.invalidResponse
        }
        
        // Check for HTTP error status codes
        guard httpResponse.statusCode == 200 else {
            // Try to decode API error response for more details
            if let errorResponse = try? JSONDecoder().decode(OpenAIError.self, from: data) {
                throw ChatGPTError.apiError(errorResponse.error.message)
            } else {
                // Fall back to generic HTTP error
                throw ChatGPTError.httpError(httpResponse.statusCode)
            }
        }
        
        // Decode the successful response
        let openAIResponse = try JSONDecoder().decode(OpenAIResponse.self, from: data)
        
        // Extract the response content
        guard let content = openAIResponse.choices.first?.message.content else {
            throw ChatGPTError.noResponseContent
        }
        
        return content
    }
}

// MARK: - Error Handling

/// Custom error types for ChatGPT API operations
/// Provides detailed, user-friendly error messages for different failure scenarios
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
    
    let requestBody = OpenAIRequest(
        model: model,
        messages: [OpenAIRequest.Message(role: "user", content: prompt)],
        temperature: OpenAIConfig.defaultTemperature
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

