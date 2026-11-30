//
//  AuthSessionManager.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 08/11/2026.
//

import Foundation
import Combine

enum AuthSessionManagerError: Error {
    case loginAlreadyInProgress
    case profileLoadAlreadyInProgress
    case noStoredSession
    case onboardingAlreadyInProgress
    case refreshInProgress
    case refreshRequiresNewLogin
}

@MainActor
final class AuthSessionManager: ObservableObject {

    @Published private(set) var isLoggingIn = false
    @Published private(set) var isLoadingCurrentUser = false
    @Published private(set) var isCompletingOnboarding = false

    @Published private(set) var hasStoredSession = false
    @Published private(set) var storedEmail: String?

    @Published private(set) var currentUser: CurrentUserResponse?
    
    private var refreshTask: Task<String, Error>?
    private var refreshRequiresNewLogin = false

    var isAuthenticated: Bool {
        currentUser != nil
    }

    var needsOnboarding: Bool {
        currentUser?.onboardingCompleted == false
    }

    func login(
        email: String,
        password: String
    ) async throws {

        guard !isLoggingIn else {
            throw AuthSessionManagerError.loginAlreadyInProgress
        }
        
        guard refreshTask == nil else {
            throw AuthSessionManagerError.refreshInProgress
        }

        isLoggingIn = true

        defer {
            isLoggingIn = false
        }

        let normalizedEmail = email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        currentUser = nil

        let tokens = try await APIClient.shared.login(
            email: normalizedEmail,
            password: password
        )

        try AuthKeychain.save(
            email: normalizedEmail,
            tokens: tokens
        )
        
        refreshRequiresNewLogin = false

        hasStoredSession = true
        storedEmail = normalizedEmail

        try await loadCurrentUser()
    }
    
    func refreshSession() async throws -> String {
        if let refreshTask {
            return try await refreshTask.value
        }
        
        guard !isLoggingIn else {
            throw AuthSessionManagerError.loginAlreadyInProgress
        }
        
        guard !refreshRequiresNewLogin else {
            throw AuthSessionManagerError.refreshRequiresNewLogin
        }
        
        guard let session = try AuthKeychain.load() else {
            throw AuthSessionManagerError.noStoredSession
        }
        
        let task = Task<String, Error> { @MainActor in
            defer {
                self.refreshTask = nil
            }
            
            do {
                let tokens = try await APIClient.shared.refreshSession(refreshToken: session.refreshToken)
                
                try AuthKeychain.save(email: session.email, tokens: tokens)
                
                self.hasStoredSession = true
                self.storedEmail = session.email
                self.refreshRequiresNewLogin = false
                
                return tokens.accessToken
            } catch {
                self.refreshRequiresNewLogin = true
                throw error
            }
        }
        
        refreshTask = task
        
        return try await task.value
    }
    
    func validAccessToken() async throws -> String {
        if let refreshTask {
            return try await refreshTask.value
        }
        
        guard !refreshRequiresNewLogin else {
            throw AuthSessionManagerError.refreshRequiresNewLogin
        }
        
        guard let session = try AuthKeychain.load() else {
            throw AuthSessionManagerError.noStoredSession
        }
        
        if session.shouldRefreshAccessToken {
            return try await refreshSession()
        }
        
        return session.accessToken
    }

    func loadCurrentUser() async throws {
        guard !isLoadingCurrentUser else {
            throw AuthSessionManagerError.profileLoadAlreadyInProgress
        }
        
        guard let session = try AuthKeychain.load() else {
            currentUser = nil
            hasStoredSession = false
            storedEmail = nil
            
            throw AuthSessionManagerError.noStoredSession
        }
        
        isLoadingCurrentUser = true
        
        defer {
            isLoadingCurrentUser = false
        }
        
        do {
            let accessToken = try await validAccessToken()
            
            let user = try await APIClient.shared.getCurrentUser(accessToken: accessToken)
            
            currentUser = user
            hasStoredSession = true
            storedEmail = session.email
            
        } catch {
            currentUser = nil
            throw error
        }
    }

    func inspectStoredSession() throws {

        let session = try AuthKeychain.load()

        hasStoredSession = session != nil
        storedEmail = session?.email

        currentUser = nil
    }
    
    
    func completeOnboarding(
        displayName: String,
        countryCode: String
    ) async throws {
        
        guard !isCompletingOnboarding else {
            throw AuthSessionManagerError.onboardingAlreadyInProgress
        }
        
        guard currentUser != nil else {
            throw AuthSessionManagerError.noStoredSession
        }
        
        let normalizedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let normalizedCountryCode = countryCode
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
        
        isCompletingOnboarding = true
        
        defer {
            isCompletingOnboarding = false
        }
        
        let accessToken = try await validAccessToken()
        
        do {
            try await APIClient.shared.completeOnboarding(displayName: normalizedName, countryOfOriginCode: normalizedCountryCode, accessToken: accessToken)
        } catch {
            let shouldCheckProfile: Bool
            
            switch error {
            case APIError.httpError(409):
                shouldCheckProfile = true
                
            case is URLError:
                shouldCheckProfile = true
                
            default:
                shouldCheckProfile = false
            }
            
            if shouldCheckProfile,
               let latestAccessToken = try? await validAccessToken(),
               let latest = try? await APIClient.shared.getCurrentUser(accessToken: latestAccessToken),
               latest.onboardingCompleted,
               latest.displayName == normalizedName,
               latest.countryOfOriginCode == normalizedCountryCode {
                
                currentUser = latest
                return
            }
            
            throw error
        }
        
        let updatedAccessToken = try await validAccessToken()
        
        let updatedUser = try await APIClient.shared.getCurrentUser(accessToken: updatedAccessToken)
        
        guard updatedUser.onboardingCompleted else {
            throw APIError.invalidResponse
        }
        
        currentUser = updatedUser
    }

}
