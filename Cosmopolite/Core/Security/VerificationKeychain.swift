//
//  VerificationKeychain.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 01/11/2026.
//

import Foundation
import Security

struct PendingEmailVerification: Codable, Sendable {
    let email: String
    let verificationToken: String
    let expiresAtUtc: Date
    
    var isExpired: Bool {
        Date() >= expiresAtUtc
    }
}

enum VerificationKeychainError: Error {
    case invalidSession
    case invalidExpiration
    case invalidStoredData
    case unexpectedStatus(OSStatus)
}

enum VerificationKeychain {
    private static let service = "com.quubiii.Cosmopolite.emailVerification"
    
    private static let account = "pendingVerification"
    
    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
    
    private static func parseExpiration(_ value: String) -> Date? {
        let fractionalFormatter = ISO8601DateFormatter()
        
        fractionalFormatter.formatOptions = [
            .withInternetDateTime,
            .withFractionalSeconds
        ]
        
        if let date = fractionalFormatter.date(from: value) {
            return date
        }
        
        let standardFormatter = ISO8601DateFormatter()
        standardFormatter.formatOptions = [.withInternetDateTime]
        
        return standardFormatter.date(from: value)
    }
    
    static func save(
        email: String,
        token: String,
        expiresAtUtc: String
    ) throws {
        guard !email.isEmpty, !token.isEmpty else {
            throw VerificationKeychainError.invalidSession
        }
        
        guard let expiration = parseExpiration(expiresAtUtc) else {
            throw VerificationKeychainError.invalidExpiration
        }
        
        guard expiration > Date() else {
            throw VerificationKeychainError.invalidSession
        }
        
        let verification = PendingEmailVerification(email: email, verificationToken: token, expiresAtUtc: expiration)
        
        let data = try JSONEncoder().encode(verification)
        
        var addQuery = query
        
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        
        let status = SecItemAdd(addQuery as CFDictionary, nil)
        
        if status == errSecDuplicateItem {
            let attributes: [String: Any] = [
                kSecValueData as String: data
            ]
            
            let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
            
            guard updateStatus == errSecSuccess else {
                throw VerificationKeychainError.unexpectedStatus(updateStatus)
            }
        } else if status != errSecSuccess {
            throw VerificationKeychainError.unexpectedStatus(status)
        }
    }
    
    static func load() throws -> PendingEmailVerification? {
        var searchQuery = query
        
        searchQuery[kSecReturnData as String] = true
        searchQuery[kSecMatchLimit as String] = kSecMatchLimitOne
        
        var result: CFTypeRef?
        
        let status = SecItemCopyMatching(searchQuery as CFDictionary, &result)
        
        if status == errSecItemNotFound {
            return nil
        }
        
        guard status == errSecSuccess else {
            throw VerificationKeychainError.unexpectedStatus(status)
        }
        
        guard let data = result as? Data else {
            throw VerificationKeychainError.invalidStoredData
        }
        
        let verification = try JSONDecoder().decode(PendingEmailVerification.self, from: data)
        
        if verification.isExpired {
            try delete()
            return nil
        }
        
        return verification
    }
    
    static func delete() throws {
        let status = SecItemDelete(query as CFDictionary)
        
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw VerificationKeychainError.unexpectedStatus(status)
        }
    }
}
