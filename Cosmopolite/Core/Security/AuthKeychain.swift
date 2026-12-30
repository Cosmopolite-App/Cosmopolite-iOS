//
//  AuthKeychain.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 08/11/2026.
//

import Foundation
import Security

struct StoredAuthSession: Codable, Sendable {

    let email: String
    let accessToken: String
    let refreshToken: String
    let accessTokenExpiresAtUtc: Date
    
    var refreshPending: Bool? = nil
    
    var hasPendingRefresh: Bool {
        refreshPending == true
    }

    var shouldRefreshAccessToken: Bool {
        Date().addingTimeInterval(60) >= accessTokenExpiresAtUtc
    }
}

enum AuthKeychainError: Error {
    case invalidTokens
    case invalidStoredData
    case unexpectedStatus(OSStatus)
}

enum AuthKeychain {

    private static let service =
        "com.quubiii.Cosmopolite.authSession."
        + APIConfiguration.environment
    private static let account = "currentUserSession"

    private static var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    static func save(
        email: String,
        tokens: AuthTokensResponse
    ) throws {

        let normalizedEmail = email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !normalizedEmail.isEmpty,
              !tokens.accessToken.isEmpty,
              !tokens.refreshToken.isEmpty,
              tokens.expiresIn > 0,
              tokens.tokenType.caseInsensitiveCompare("Bearer") == .orderedSame else {
            throw AuthKeychainError.invalidTokens
        }

        let expiration = Date().addingTimeInterval(
            TimeInterval(tokens.expiresIn)
        )

        let authSession = StoredAuthSession(
            email: normalizedEmail,
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
            accessTokenExpiresAtUtc: expiration,
            refreshPending: false
        )

        let data = try JSONEncoder().encode(authSession)

        var addQuery = query

        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] =
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly

        let status = SecItemAdd(
            addQuery as CFDictionary,
            nil
        )

        if status == errSecDuplicateItem {

            let attributes: [String: Any] = [
                kSecValueData as String: data
            ]

            let updateStatus = SecItemUpdate(
                query as CFDictionary,
                attributes as CFDictionary
            )

            guard updateStatus == errSecSuccess else {
                throw AuthKeychainError.unexpectedStatus(updateStatus)
            }

        } else if status != errSecSuccess {
            throw AuthKeychainError.unexpectedStatus(status)
        }
    }
    
    static func markRefreshStarted(
        _ session: StoredAuthSession
    ) throws {

        var updatedSession = session

        updatedSession.refreshPending = true

        let data = try JSONEncoder().encode(updatedSession)

        let attributes: [String: Any] = [
            kSecValueData as String: data
        ]

        let status = SecItemUpdate(
            query as CFDictionary,
            attributes as CFDictionary
        )

        guard status == errSecSuccess else {
            throw AuthKeychainError.unexpectedStatus(status)
        }
    }

    static func load() throws -> StoredAuthSession? {

        var searchQuery = query

        searchQuery[kSecReturnData as String] = true
        searchQuery[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?

        let status = SecItemCopyMatching(
            searchQuery as CFDictionary,
            &result
        )

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess else {
            throw AuthKeychainError.unexpectedStatus(status)
        }

        guard let data = result as? Data else {
            throw AuthKeychainError.invalidStoredData
        }

        guard let session = try? JSONDecoder().decode(
            StoredAuthSession.self,
            from: data
        ) else {
            throw AuthKeychainError.invalidStoredData
        }

        return session
    }
    
    static func delete() throws {

        let status = SecItemDelete(
            query as CFDictionary
        )

        guard status == errSecSuccess ||
              status == errSecItemNotFound else {
            throw AuthKeychainError.unexpectedStatus(status)
        }
    }
}

