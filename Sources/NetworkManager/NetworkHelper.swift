//
//  NetworkHelper.swift
//  NetworkManager
//
//  Created by Sandeep Nigam.
//

import Foundation

// MARK: - Network Configuration Protocol
/// Protocol for providing network configuration settings
public protocol NetworkConfiguration {
    var timeoutInterval: TimeInterval { get }
}
public protocol URLSessionProtocol: AnyObject {
    var session: URLSession { get }
}

open class URLSessionManager: URLSessionProtocol {
    //1 IMPORTANT: strong reference. URLSession retains its delegate, but we also
    // / need to keep it reachable so callers can update the SSL configuration
    /// later (and to avoid the delegate being deallocated when a temporary default value is passed in).
    public private(set) var sessionProtocol: MyAIPinningURLSessionProtcol
    public var session: URLSession
    public init(
        sessionProtocol: MyAIPinningURLSessionProtcol? = nil,
        configuration: NetworkConfiguration? = nil,
        sslConfiguration: SSLPinningConfiguration? = nil
    ) {
        // Build (or accept) a strongly-held pinning delegate that already
        // carries the SSL configuration so pinning works from the first request.
        let delegate = sessionProtocol
        ?? MyAIPinningURLSessionDelegate (sslConfiguration: sslConfiguration)
        self.sessionProtocol = delegate
        
        let
        sessionConfig = URLSessionConfiguration.default
        let
        timeout = configuration?.timeoutInterval ?? 60.0
        sessionConfig.timeoutIntervalForRequest = timeout
        sessionConfig.timeoutIntervalForResource = timeout
        sessionConfig.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: sessionConfig,
                                  delegate: delegate, delegateQueue: nil)
    }
}
// MARK: - NetworkManagerProtocol
public protocol MyAINetworkManagerProtocol {
    
    ///  APl for networking request
    /// - Parameters:
    ///    - serviceType: Endpoint
    /// - inputPayload: Input Payload for GET and Post Request
    /// - queryPayload: Query Payload used for embed into URL, even when request method is POST
    ///    - type: Response Type
    ///    - apiType: API method Type i.e GET, POST
    /// - Returns: Response Type returns
    
    func apiCommunication<T: Decodable> (
        serviceType: AIServiceType,
        inputPayload: Encodable?,
        queryPayload: Encodable?,
        type: T.Type,
        apiType: HttpMethod
    ) async throws -> T
    
    func uploadData<T: Decodable>(to serviceType: AIServiceType, inputPayload: [String: String], media: UploadableData?, type:T.Type) async throws -> T
    func uploadMultipleData<T: Decodable>(to serviceType: AIServiceType, inputPayload: [String: String], media: [UploadableData]?, type: T.Type) async throws -> T
    func downloadFileFromUrl(from urlString: String) async throws -> URL // No generic type needed
    var sessionTaskDelegate: URLSessionTaskDelegate? { get set }
}

public extension MyAINetworkManagerProtocol {
    func apiCommunication<T: Decodable> (
        serviceType: AIServiceType,
        inputPayload: Encodable? = nil,
        queryPayload: Encodable? = nil,
        type: T.Type,
        apiType: HttpMethod
    ) async throws -> T {
        try await apiCommunication(
            serviceType: serviceType,
            inputPayload: inputPayload,
            queryPayload: queryPayload, type: type,
            apiType: apiType
        )
    }
    func uploadData<T: Decodable>(to serviceType: AIServiceType, inputPayload: [String: String], media: UploadableData?, type: T.Type) async throws -> T {
        try await uploadData(to: serviceType, inputPayload: inputPayload, media: media, type: type)
    }
    
    // Correctly implemented method to download a file from a URL and save it locally
    func downloadFileFromUrl(from urlString: String) async throws -> URL {
        guard let url = URL (string: urlString) else {
            throw URLError (. badURL)
        }
        let (data, response) = try await URLSession.shared.download(from: url)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw URLError (.badServerResponse)
        }
        let fileManager = FileManager.default
        let destinationURL = fileManager.temporaryDirectory.appendingPathComponent(url.lastPathComponent)
        
        try fileManager.moveItem(at: data, to: destinationURL)
        return destinationURL
    }
}

public extension MyAINetworkManagerProtocol {
    /// Method to validate response
    /// - Parameter statusCode: Response status code
    /// - Returns: Network error type
    func validateResponseError(statusCode: Int) -> NetworkError {
        switch statusCode {
            // 3xx
        case 300...308:
            return NetworkError.customError(msg: "Client must take additional action to complete the request. \nStatus code: \(statusCode) ")
            // 4xx
        case 400:
            return NetworkError.badRequest
        case 401:
            return NetworkError.unauthorized
        case 403:
            return NetworkError.forbidden
        case 404: return NetworkError.notFound
        case 405...421, 424...499: return NetworkError.clientError
        case 422: return NetworkError.reportExists
            // 5xx
        case 500...599: return (NetworkError.internalServerError)
            // Fallback to default if no status code matches
        default: return (NetworkError.customError(msg: "NetworkError.Failed" + "\n Status code: \(statusCode)"))
        }
    }
    
    /// Add headers to URL request from a dictionary of key/values.
    func addHeadersInURLRequest (in request: inout URLRequest, headers: [String: String]?) {
        guard let headers = headers else { return }
        for (key, value) in headers {
            request.setValue (value, forHTTPHeaderField: key)
        }
    }
}

public enum NetworkError: Error, Equatable {
    case noNetwork
    case jsonEncodingFailed (error: Error)
    case badRequest
    case forbidden
    case unauthorized
    case notFound
    case clientError
    case internalServerError
    case failed
    case noData
    case noResponse
    case urlEncodingFailed
    case missingURL
    case reportExists
    case customError(msg: String)
    
    public static func == (lhs: NetworkError, rhs: NetworkError) -> Bool {
        switch (lhs, rhs) {
        case (.noNetwork, .noNetwork), (.badRequest, .badRequest), (.forbidden, .forbidden), (.unauthorized, .unauthorized), (.notFound, .notFound), (.clientError, .clientError), (.internalServerError, .internalServerError), (.failed, .failed), (.noData, .noData), (.noResponse, .noResponse), (.urlEncodingFailed, .urlEncodingFailed), (.missingURL, .missingURL) , (.reportExists, .reportExists):
            return true
        case (.jsonEncodingFailed(let error), .jsonEncodingFailed(let error1)):
            return error.localizedDescription == error1.localizedDescription
        case (.customError(let error), .customError(let error1)):
            return error == error1
        default: return false
        }
    }
}

extension NetworkError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .urlEncodingFailed:
            return "Failed to encode the URL. Please check the URL format."
        case .missingURL:
            return "The URL is missing. Ensure that a valid URL is provided."
        case .unauthorized:
            return "Unauthorized access. Please check your authentication credentials."
        case .badRequest:
            return "Bad request. The server could not understand the request."
        case .forbidden:
            return "Access forbidden. You do not have permission to access this resource."
        case .notFound:
            return "Resource not found. The requested resource could not be found on the server."
        case .internalServerError:
            return "Internal server error. Something went wrong on the server side."
        case .failed:
            return "Network request failed. Please try again later."
        case .noData:
            return "No data received from the server. Please check your connection or try again."
        case .clientError:
            return "Client error occurred. Please check your request and try again."
        case .noResponse:
            return "No response received from the server. Ensure that the server is reachable."
        case .reportExists:
            return "NetworkError.ReportExists"
        case .noNetwork:
            return "No network connection available. Please check your internet settings."
        case .jsonEncodingFailed(error: let error):
            return "\(error.localizedDescription)"
        case let . customError(msg) :
            return "\(msg) "
        }
    }
}

/// MARK: - HTTP Methods public enum HttpMethod:
public enum HttpMethod: String {
    case POST
    case GET
    case DELETE
    case PUT
    case PATCH
}

// MARK: - JSON Serialization
public extension Encodable {
    /// Converting object to postable dictionary
    func toDictionary(_ encoder: JSONEncoder = JSONEncoder ()) throws -> [String: Any] {
        let data = try encoder.encode(self)
        let object = try JSONSerialization.jsonObject(with: data)
        if let json = object as? [String: Any] { return json }
        let context = DecodingError.Context(codingPath: [], debugDescription: "Deserialized object is not a dictionary")
        throw DecodingError.typeMismatch(type(of: object), context)
    }
    func toData(_ encoder: JSONEncoder = JSONEncoder ()) throws -> Data {
        return self.getEncodedJSONString().data(using: .utf8)!
    }
    func getEncodedJSONString() -> String {
        do {
            //
            let jsonEncoder = JSONEncoder ()
            let jsonData = try jsonEncoder.encode(self)
            if let jsonStringPayload = String(data: jsonData, encoding: .utf8) {
                //print ("Request Params are: \(jsonStringPayload)")
                //print ("Request Params are: \(jsonData.prettyPrintedJS0NString)")
                debugPrint("Request Params are: \(jsonData.prettyPrintedJSONString ?? "")")
                return jsonStringPayload
            }
        } catch {
            print ("Encoding Error: -- \(error)")
        }
        return ""
    }
    
    func encodeGetRequest (urlRequest: inout URLRequest) throws {
        guard let url = urlRequest.url else { throw NetworkError.missingURL }
        if var urlComponents = URLComponents(url: url, resolvingAgainstBaseURL: false),
           let parameters = try? self.toDictionary(), parameters.isEmpty == false {
            urlComponents.queryItems = parameters.map {
                URLQueryItem(name: $0, value: "\($1)")
            }
            guard let newURL = urlComponents.url
            else {
                throw NetworkError.urlEncodingFailed
            }
            urlRequest.url = newURL
        }
    }
    
    func encodeParameterInUrl(url: inout URL) throws {
        if
            var urlComponents = URLComponents(url: url, resolvingAgainstBaseURL: false),
            let parameters = try? self.toDictionary(), parameters.isEmpty == false {
            urlComponents .queryItems = parameters.map {
                URLQueryItem (name: $0, value: "\($1)")
            }
            guard let newURL = urlComponents.url else {
                throw NetworkError.urlEncodingFailed
            }
            url = newURL
        }
    }
}

fileprivate extension Data {
    var prettyPrintedJSONString: NSString? {   /// NSString gives us a nice sanitized debugDescription
        guard let object = try? JSONSerialization.jsonObject(with: self, options: []),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted]),
              let prettyPrintedString = NSString(data: data, encoding: String.Encoding.utf8.rawValue) else { return nil }
        return prettyPrintedString
    }
}

