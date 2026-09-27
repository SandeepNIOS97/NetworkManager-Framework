# NetworkManager-Framework

A reusable, injectable networking framework for Swift with SSL Pinning, API management, file uploads, and a clean, scalable API calling layer.

## Features

- 🔒 **SSL Pinning** - Secure certificate pinning for enhanced security
- 🔄 **API Management** - Centralized API configuration and management
- 📤 **File Uploads** - Seamless file upload capabilities with multipart/form-data support
- 💉 **Dependency Injection** - Clean architecture with fully injectable dependencies
- 🏗️ **Scalable API Layer** - Extensible API calling layer for easy maintenance and growth
- ⚙️ **Configurable** - Flexible configuration for different environments
- 📊 **Request/Response Handling** - Automatic serialization and error handling
- 🔄 **Token Refresh** - Automatic token refresh on 401 responses
- 📱 **Network Connectivity** - Built-in network connectivity monitoring

## Installation

### CocoaPods

Add the following to your `Podfile`:

```ruby
pod 'NetworkManager-Framework'
```

Then run:

```bash
pod install
```

### SPM (Swift Package Manager)

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/SandeepNIOS97/NetworkManager-Framework.git", from: "1.0.0")
]
```

## Quick Start

### Basic Setup

```swift
import NetworkManager_Framework

// Initialize the NetworkManager with configuration
let networkConfig = MyNetworkConfiguration() // Implement NetworkConfigurationProvider
let networkManager = MyAINetworkManager(configProvider: networkConfig)

// Or use the shared singleton instance
MyAINetworkManager.shared.configure(
    configProvider: networkConfig,
    headerProvider: MyCustomHeaderProvider(),
    connectivityMonitor: MyReachability()
)
```

### Making API Requests

```swift
// Define your service endpoints
struct UserService: AIServiceType {
    func getUrl() -> String {
        return "https://api.example.com/users"
    }
}

// Simple GET request
let service = UserService()
do {
    let users: [User] = try await MyAINetworkManager.shared.apiCommunication(
        serviceType: service,
        type: [User].self,
        apiType: .GET
    )
    print("Users fetched: \(users)")
} catch let error as NetworkError {
    print("Error: \(error)")
}

// POST request with data
struct CreateUserService: AIServiceType {
    func getUrl() -> String {
        return "https://api.example.com/users"
    }
}

let userData = User(name: "John", email: "john@example.com")
do {
    let createdUser: User = try await MyAINetworkManager.shared.apiCommunication(
        serviceType: CreateUserService(),
        inputPayload: userData,
        type: User.self,
        apiType: .POST
    )
    print("User created: \(createdUser)")
} catch {
    print("Error: \(error)")
}
```

### File Upload

```swift
// Single file upload
struct UploadService: AIServiceType {
    func getUrl() -> String {
        return "https://api.example.com/upload"
    }
}

let fileData = /* your file data */
let uploadableFile = UploadableData(
    key: "file",
    filename: "document.pdf",
    mimeType: "application/pdf",
    data: fileData
)

do {
    let response: UploadResponse = try await MyAINetworkManager.shared.uploadData(
        to: UploadService(),
        inputPayload: ["userId": "123"],
        media: uploadableFile,
        type: UploadResponse.self
    )
    print("Upload successful: \(response)")
} catch {
    print("Upload failed: \(error)")
}

// Multiple files upload
let files = [file1, file2, file3]
do {
    let response: UploadResponse = try await MyAINetworkManager.shared.uploadMultipleData(
        to: UploadService(),
        inputPayload: ["userId": "123"],
        media: files,
        type: UploadResponse.self
    )
    print("Multiple files uploaded: \(response)")
} catch {
    print("Upload failed: \(error)")
}
```

### SSL Pinning

```swift
// Configure SSL pinning during setup
let sslConfig = SSLPinningConfiguration(
    certificates: [/* your certificates */],
    validateHostname: true
)

MyAINetworkManager.shared.configure(
    sslPiningConfiguration: sslConfig,
    configProvider: networkConfig
)
```

## Configuration

### Network Configuration Provider

Implement the `NetworkConfigurationProvider` protocol to provide network settings:

```swift
class MyAppNetworkConfig: NetworkConfigurationProvider {
    var timeoutInterval: TimeInterval { 30.0 }
    var maxRetryLimit: Int { 3 }
    var refererValue: String { "https://example.com" }
    var deviceType: String { "iOS" }
    var appVersion: String { "1.0.0" }
    var osVersion: String { UIDevice.current.systemVersion }
    var deviceModel: String { UIDevice.current.model }
    
    func getBearerToken() -> String? {
        return "your_auth_token"
    }
}
```

### Custom Headers

Implement the `RequestHeaderProvider` protocol for custom headers:

```swift
class MyCustomHeaderProvider: RequestHeaderProvider {
    func defaultHeaders(for request: URLRequest) -> [String: String] {
        return [
            "Authorization": "Bearer your_token",
            "Content-Type": "application/json",
            "X-Custom-Header": "custom-value"
        ]
    }
    
    func uploadHeaders(for request: URLRequest, boundary: String) -> [String: String] {
        return [
            "Content-Type": "multipart/form-data; boundary=\(boundary)",
            "Authorization": "Bearer your_token"
        ]
    }
}

// Set the custom header provider
MyAINetworkManager.shared.setHeaderProvider(MyCustomHeaderProvider())
```

### Session/Authentication Management

Implement the `SessionProtocol` for token management:

```swift
class MyAppSession: SessionProtocol {
    var getUserAccessToken: String? {
        return KeychainManager.getToken()
    }
    
    func retrieveNewToken() async throws {
        // Implement token refresh logic
        let newToken = try await refreshAuthToken()
        try KeychainManager.saveToken(newToken)
    }
    
    func checkTokenExpiration() -> Bool {
        // Return true if token is expired
        return false
    }
    
    func isUserLoggedIn() -> Bool {
        return getUserAccessToken != nil
    }
}

// Configure the session provider
MyAINetworkManager.shared.setSessionProvider(MyAppSession())
```

### Network Connectivity Monitoring

Implement the `NetworkConnectivityProtocol` to monitor network status:

```swift
class MyReachability: NetworkConnectivityProtocol {
    var isConnected: Bool {
        // Check network connectivity using Reachability or Network framework
        return true
    }
}

MyAINetworkManager.shared.setConnectivityMonitor(MyReachability())
```

## Dependency Injection

This framework supports clean dependency injection patterns:

```swift
protocol APIServiceProtocol {
    func fetchUsers() async throws -> [User]
}

class APIService: APIServiceProtocol {
    private let networkManager: MyAINetworkManager
    
    init(networkManager: MyAINetworkManager = MyAINetworkManager.shared) {
        self.networkManager = networkManager
    }
    
    func fetchUsers() async throws -> [User] {
        return try await networkManager.apiCommunication(
            serviceType: UserService(),
            type: [User].self,
            apiType: .GET
        )
    }
}

// Usage with dependency injection
let apiService = APIService(networkManager: MockNetworkManager()) // Easy to mock for testing
```

## Error Handling

The framework provides error handling through the `NetworkError` enum:

```swift
enum NetworkError: Error {
    case urlEncodingFailed
    case noNetwork
    case noResponse
    case customError(msg: String)
    // ... other error cases
}

do {
    let data: SomeType = try await MyAINetworkManager.shared.apiCommunication(
        serviceType: service,
        type: SomeType.self,
        apiType: .GET
    )
} catch let error as NetworkError {
    switch error {
    case .noNetwork:
        print("No network connection available")
    case .customError(let msg):
        print("Custom error: \(msg)")
    case .urlEncodingFailed:
        print("URL encoding failed")
    default:
        print("Error: \(error)")
    }
} catch {
    print("Unknown error: \(error)")
}
```

## Advanced Usage

### Automatic Token Refresh

The framework automatically handles 401 responses and attempts to refresh the token:

```swift
// Configure session provider with token refresh logic
MyAINetworkManager.shared.setSessionProvider(MyAppSession())

// Token refresh will happen automatically on 401 responses
// The request will be retried up to maxRetryLimit times
```

### HTTP Methods

The framework supports all standard HTTP methods through the `HttpMethod` enum:

```swift
// GET request
try await networkManager.apiCommunication(
    serviceType: service,
    type: ResponseType.self,
    apiType: .GET
)

// POST request
try await networkManager.apiCommunication(
    serviceType: service,
    inputPayload: body,
    type: ResponseType.self,
    apiType: .POST
)

// PUT request
try await networkManager.apiCommunication(
    serviceType: service,
    inputPayload: body,
    type: ResponseType.self,
    apiType: .PUT
)

// DELETE request
try await networkManager.apiCommunication(
    serviceType: service,
    inputPayload: body,
    type: ResponseType.self,
    apiType: .DELETE
)
```

### Query Parameters

```swift
// Query parameters can be passed using queryPayload
try await networkManager.apiCommunication(
    serviceType: service,
    queryPayload: QueryParams(page: 1, limit: 10),
    type: ResponseType.self,
    apiType: .GET
)
```

## Testing

The framework is designed with testability in mind through dependency injection:

```swift
// Mock NetworkManager for testing
class MockNetworkManager: MyAINetworkManagerProtocol {
    var mockData: Decodable?
    var mockError: NetworkError?
    
    func apiCommunication<T: Decodable>(
        serviceType: AIServiceType,
        inputPayload: Encodable? = nil,
        queryPayload: Encodable? = nil,
        type: T.Type,
        apiType: HttpMethod
    ) async throws -> T {
        if let error = mockError {
            throw error
        } else if let data = mockData as? T {
            return data
        }
        throw NetworkError.customError(msg: "No mock data")
    }
}

// Use in tests
let mockNetworkManager = MockNetworkManager()
mockNetworkManager.mockData = expectedUsers
let apiService = APIService(networkManager: mockNetworkManager)
let users = try await apiService.fetchUsers()
XCTAssertEqual(users.count, expectedUsers.count)
```

## Token Refresh Notification

When token refresh fails, a notification is posted:

```swift
NotificationCenter.default.addObserver(
    forName: NSNotification.Name("MyAINetwork.tokenRefreshFailed"),
    object: nil,
    queue: .main
) { _ in
    // Handle token refresh failure, e.g., redirect to login
}
```

## Requirements

- iOS 13.0+
- Swift 5.5+
- Xcode 12.0+

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Support

For issues, questions, or suggestions, please [open an issue](https://github.com/SandeepNIOS97/NetworkManager-Framework/issues).

---

**Developed by [Sandeep NIOS](https://github.com/SandeepNIOS97)**
