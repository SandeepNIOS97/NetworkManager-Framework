# NetworkManager-Framework

A reusable, injectable networking framework for Swift with SSL Pinning, API management, file uploads, and a clean, scalable API calling layer.

## Features

- 🔒 **SSL Pinning** - Secure certificate pinning for enhanced security
- 🔄 **API Management** - Centralized API configuration and management
- 📤 **File Uploads** - Seamless file upload capabilities with progress tracking
- 💉 **Dependency Injection** - Clean architecture with injectable dependencies
- 🏗️ **Scalable API Layer** - Extensible API calling layer for easy maintenance and growth
- ⚙️ **Configurable** - Flexible configuration for different environments
- 📊 **Request/Response Handling** - Automatic serialization and error handling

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

// Initialize the NetworkManager
let networkManager = NetworkManager()

// Configure with your base URL
networkManager.configure(baseURL: "https://api.example.com")
```

### Making API Requests

```swift
// Simple GET request
networkManager.get(endpoint: "/users") { (result: Result<[User], NetworkError>) in
    switch result {
    case .success(let users):
        print("Users fetched: \(users)")
    case .failure(let error):
        print("Error: \(error)")
    }
}

// POST request with data
let userData = User(name: "John", email: "john@example.com")
networkManager.post(endpoint: "/users", body: userData) { (result: Result<User, NetworkError>) in
    // Handle response
}
```

### File Upload

```swift
let fileURL = URL(fileURLWithPath: "/path/to/file")
networkManager.uploadFile(
    endpoint: "/upload",
    fileURL: fileURL,
    progress: { progress in
        print("Upload progress: \(progress * 100)%")
    }
) { (result: Result<UploadResponse, NetworkError>) in
    // Handle response
}
```

### SSL Pinning

```swift
// Configure SSL pinning during setup
let pinningConfig = SSLPinningConfig(
    certificates: [/* your certificates */],
    validateHostname: true
)
networkManager.configureSSLPinning(config: pinningConfig)
```

## Configuration

### Environment Setup

```swift
enum NetworkEnvironment {
    case development
    case staging
    case production
    
    var baseURL: String {
        switch self {
        case .development:
            return "https://dev-api.example.com"
        case .staging:
            return "https://staging-api.example.com"
        case .production:
            return "https://api.example.com"
        }
    }
}

let networkManager = NetworkManager(environment: .production)
```

### Custom Headers

```swift
var headers: [String: String] = [:]
headers["Authorization"] = "Bearer token"
headers["Content-Type"] = "application/json"

networkManager.setDefaultHeaders(headers)
```

## Dependency Injection

This framework supports clean dependency injection patterns:

```swift
protocol NetworkServiceProtocol {
    func fetchData(endpoint: String, completion: @escaping (Result<Data, NetworkError>) -> Void)
}

class APIService: NetworkServiceProtocol {
    private let networkManager: NetworkManager
    
    init(networkManager: NetworkManager = NetworkManager()) {
        self.networkManager = networkManager
    }
    
    func fetchData(endpoint: String, completion: @escaping (Result<Data, NetworkError>) -> Void) {
        networkManager.get(endpoint: endpoint, completion: completion)
    }
}

// Usage
let apiService = APIService(networkManager: mockNetworkManager) // Easy to mock for testing
```

## Error Handling

The framework provides comprehensive error handling:

```swift
enum NetworkError: Error {
    case invalidURL
    case noData
    case decodingError
    case serverError(statusCode: Int)
    case networkError(Error)
    case sslPinningFailure
}

networkManager.get(endpoint: "/data") { (result: Result<Data, NetworkError>) in
    switch result {
    case .success(let data):
        // Handle success
        break
    case .failure(let error):
        switch error {
        case .serverError(let code):
            print("Server error: \(code)")
        case .sslPinningFailure:
            print("SSL Pinning validation failed")
        case .networkError(let underlyingError):
            print("Network error: \(underlyingError)")
        default:
            print("Error: \(error)")
        }
    }
}
```

## Advanced Usage

### Custom Request Interceptors

```swift
networkManager.addRequestInterceptor { request in
    var modifiedRequest = request
    modifiedRequest.setValue("custom-value", forHTTPHeaderField: "X-Custom-Header")
    return modifiedRequest
}
```

### Response Interceptors

```swift
networkManager.addResponseInterceptor { response, data in
    // Process response before returning to caller
    return (response, data)
}
```

### Retry Policy

```swift
let retryPolicy = RetryPolicy(maxRetries: 3, delay: 1.0)
networkManager.setRetryPolicy(retryPolicy)
```

## Testing

The framework is designed with testability in mind:

```swift
// Mock NetworkManager for testing
class MockNetworkManager: NetworkManagerProtocol {
    var mockData: Data?
    var mockError: NetworkError?
    
    func get(endpoint: String, completion: @escaping (Result<Data, NetworkError>) -> Void) {
        if let error = mockError {
            completion(.failure(error))
        } else if let data = mockData {
            completion(.success(data))
        }
    }
}

// Use in tests
let mockNetworkManager = MockNetworkManager()
mockNetworkManager.mockData = expectedData
let apiService = APIService(networkManager: mockNetworkManager)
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