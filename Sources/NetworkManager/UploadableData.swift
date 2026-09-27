//
//  UploadableData.swift
//  NetworkManager
//
//  Created by Sandeep Nigam.
//

import Foundation
#if canImport(UIKit)
import UIKit
#endif

public protocol UploadableData {
    var key: String { get }
    var filename: String { get }
    var data: Data { get }
    var mimeType: String { get }
}

#if canImport (UIKit)
public enum MediaType {
    case jpeg (UIImage)
    case png (UIImage)
    case pdf (URL)
    
    public static func from(fileURL: URL) throws -> MediaType {
        guard let data = try? Data(contentsOf: fileURL) else {
            throw NSError (domain: "MediaUploadData", code: 1, userInfo: [NSLocalizedDescriptionKey: "Failed to load file data"])
        }
        
        let fileExtension = fileURL.pathExtension.lowercased()
        switch fileExtension {
        case "jpeg", "jpg":
            guard let image = UIImage (data: data) else {
                throw NSError (domain: "MediaUploadData", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to create JPEG image from data"])
            }
            return jpeg (image)
        case "png":
            guard let image = UIImage (data: data) else {
                throw NSError (domain: "MediaUploadData", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to create PNG image from data"])
            }
            return .png (image)
        case "pdf":
            return .pdf(fileURL)
        default:
            throw NSError (domain: "MediaUploadData", code: 2, userInfo: [NSLocalizedDescriptionKey: "Unsupported file type"])
        }
    }
    public var mimeType: String {
        switch self {
            
        case .jpeg:
            return "image/jpeg"
        case .png:
            return "image/png"
        case .pdf(let url):
            let fileExtension = url.pathExtension.lowercased()
            switch fileExtension {
            case "jpeg", "jpg":
                return "image/jpeg"
            case "png":
                return "image/png"
            default:
                return "application/pdf"
            }
        }
    }
    
    public func generateData () throws -> Data {
        switch self {
        case .jpeg(let image):
            guard let data = image.jpegData(compressionQuality: 1.0) else {
                throw NSError(domain: "MediaUploadData", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to generate JPEG data"])
            }
            return data
        case .png(let image):
            guard let data = image.pngData() else {
                throw NSError(domain: "MediaUploadData", code: 0, userInfo: [NSLocalizedDescriptionKey: "Failed to generate PNG data"])
            }
            return data
        case .pdf(let url) :
            return try Data(contentsOf: url)
        }
    }
}

public struct MediaUploadData: UploadableData{
    public let key: String
    public let filename: String
    public let data: Data
    public let mimeType: String
    public init?(type: MediaType, key: String, originalFileName: String? = nil) {
        self.key = key
        self.mimeType = type .mimeType
        switch type {
        case .jpeg, .png:
            self.filename = originalFileName ?? "image_\(arc4random()).jpeg"
        case .pdf:
            self.filename = originalFileName ?? "document_\(arc4random()).pdf"
        }
        do {
            self.data = try type.generateData()
        }
        catch {
            // Framework should not depend on app-specific logging
            print ("MediaUploadData: Failed to generate data - \(error)")
            return nil
        }
    }
}
#endif
