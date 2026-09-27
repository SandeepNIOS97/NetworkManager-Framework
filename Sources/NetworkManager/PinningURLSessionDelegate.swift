//
//  PinningURLSessionDelegate.swift
//  NetworkManager
//
//  Created by Sandeep Nigam.
//

import Foundation
import CryptoKit

// MARK: - SSL Configuration Protocol
/// Protocol for providing SSL pinning configuration
public protocol SSLPinningConfiguration {
    ///     Whether SSL pinning should be enabled
    func shouldEnableSSLPinning() -> Bool
    /// Get the list of trusted SSL certificate keys
    func getTrustedSSLKeys () -> [String]
    /// Get local fallbck SSL keys
    func getLocalSSLKeys () -> [String]
}

public protocol MyAIPinningURLSessionProtcol: AnyObject, URLSessionDelegate {
}

open class MyAIPinningURLSessionDelegate: NSObject, @unchecked Sendable {
    private enum PinningError: Error {
        case noCertificatesFromServer
        case failedToGetPublicKey
        case failedToGetDataFromPublicKey
        case receivedWrongCertificate
        
    }
    
    private var sslConfiguration: SSLPinningConfiguration?
    private
    let rsa2048ASN1Header:
    [UInt8] = [
        0x30,0x82, 0x01, 0x22, 0x30, 0x0D, 0x06, 0x09, 0x2A, 0x86, 0x48, 0x86,
        0xF7, 0x00, 0x05, 0x00, 0xF7, 0x0D, 0x01, 0x01, 0x01, 0x03, 0x82, 0x01
    ]
    
    public init (sslConfiguration: SSLPinningConfiguration? = nil) {
        self.sslConfiguration = sslConfiguration
        super.init()
    }
    
    ///    Inject / replace the SSL configuration after initialization.
    /// Useful when Remote Config values arrive after the URLSession has
    ///  already been created.
    public func updateSSLConfiguration(_ configuration: SSLPinningConfiguration?) {
        self.sslConfiguration = configuration
    }
    
    private func validateAndGetTrust(with challenge: URLAuthenticationChallenge) throws -> SecTrust {
        // Step 2
        guard let trust = challenge.protectionSpace.serverTrust,
              let trustCertificateChain = SecTrustCopyCertificateChain (trust)
                as? [SecCertificate],
              !trustCertificateChain.isEmpty
        else {
            throw PinningError.noCertificatesFromServer
        }
        let trustedKeys = sslConfiguration?.getTrustedSSLKeys() ?? []
        let localKeys = sslConfiguration?.getLocalSSLKeys () ?? []
        for serverCertificate in trustCertificateChain {
            let publicKey = try getPublicKey(for: serverCertificate)
            let publicKeyHash = try getKeyHash(of: publicKey)
            print ("SSL Pinning - publicKeyHash: \(publicKeyHash)")
            
            print("SSL Pinning - trustedKeys: \(trustedKeys) ")
            print ("SSL Pinning - localKeys: \(localKeys)")
            if trustedKeys.contains (publicKeyHash) {
                return trust
            } else if localKeys.contains (publicKeyHash) {
                return trust
            }
        }
        throw PinningError.receivedWrongCertificate
    }
    
    private func validate(
        challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        do {
            // Step 1
            let trust = try validateAndGetTrust(with: challenge)
            // Step 6
            completionHandler(.useCredential, URLCredential(trust: trust))
        }catch {
            print("X SSL pinning failed: \(error)")
            completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }
    
    private func getPublicKey(for certificate: SecCertificate) throws -> SecKey {
        let policy = SecPolicyCreateBasicX509()
        var trust: SecTrust?
        // Step 3
        let trustCreationStatus = SecTrustCreateWithCertificates(certificate, policy, &trust)
        
        if let trust,
           trustCreationStatus == errSecSuccess,
           let publicKey = SecTrustCopyKey(trust) {
            return publicKey
        } else {
            throw PinningError.failedToGetPublicKey
        }
    }
    
    private func getKeyHash(of publicKey: SecKey) throws -> String {
        guard let publicKeyCFData = SecKeyCopyExternalRepresentation(publicKey, nil) else {
            throw PinningError.failedToGetDataFromPublicKey
        }
        // Step 4
        let publicKeyData = (publicKeyCFData as NSData) as Data
        var publicKeyWithHeaderData = Data (rsa2048ASN1Header)
        publicKeyWithHeaderData.append (publicKeyData)
        let publicKeyHashData = Data(SHA256.hash(data: publicKeyWithHeaderData))
        return publicKeyHashData.base64EncodedString()
    }
}

extension MyAIPinningURLSessionDelegate: MyAIPinningURLSessionProtcol {
    public func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard let config = sslConfiguration,
              config.shouldEnableSSLPinning(),
              !config.getTrustedSSLKeys().isEmpty else {
            completionHandler (.performDefaultHandling, nil)
            return
        }
        validate(challenge: challenge, completionHandler: completionHandler)
    }
}
