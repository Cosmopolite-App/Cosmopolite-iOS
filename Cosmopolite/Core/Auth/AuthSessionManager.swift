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
    case sessionChanged
    case logoutAlreadyInProgress
}

enum AuthSessionState: Equatable, Sendable {
    case restoring
    case unauthenticated
    case authenticated
    case connectionUnavailable
    case requiresNewLogin
    case restorationFailed
}

@MainActor
final class AuthSessionManager: ObservableObject {

    @Published private(set) var sessionState: AuthSessionState = .restoring
    
    @Published private(set) var isLoggingIn = false
    @Published private(set) var isLoggingOut = false
    @Published private(set) var isLoadingCurrentUser = false
    @Published private(set) var isCompletingOnboarding = false

    @Published private(set) var hasStoredSession = false
    @Published private(set) var storedEmail: String?

    @Published private(set) var currentUser: CurrentUserResponse?
    
    private var refreshTask: Task<String, Error>?
    private var refreshRequiresNewLogin = false
    private var sessionGeneration = UUID()
    private var isAcquiringLoginTokens = false
    private var isRestoringSession = false

    var isAuthenticated: Bool {
        sessionState == .authenticated && currentUser != nil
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
        
        guard !isLoggingOut else {
            throw AuthSessionManagerError.logoutAlreadyInProgress
        }

        guard refreshTask == nil else {
            throw AuthSessionManagerError.refreshInProgress
        }

        guard !isLoadingCurrentUser else {
            throw AuthSessionManagerError.profileLoadAlreadyInProgress
        }

        guard !isCompletingOnboarding else {
            throw AuthSessionManagerError.onboardingAlreadyInProgress
        }

        isLoggingIn = true
        isAcquiringLoginTokens = true

        sessionGeneration = UUID()
        let generation = sessionGeneration

        defer {
            isAcquiringLoginTokens = false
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

        try ensureSessionGeneration(generation)

        try AuthKeychain.save(
            email: normalizedEmail,
            tokens: tokens
        )

        refreshRequiresNewLogin = false

        hasStoredSession = true
        storedEmail = normalizedEmail

        isAcquiringLoginTokens = false

        try await loadCurrentUser()
    }
    
    
    func logout() async throws {

        guard !isLoggingOut else {
            throw AuthSessionManagerError.logoutAlreadyInProgress
        }

        guard !isLoggingIn else {
            throw AuthSessionManagerError.loginAlreadyInProgress
        }

        isLoggingOut = true

        defer {
            isLoggingOut = false
        }

        let storedSession = try AuthKeychain.load()

        // Remove persisted credentials before ending
        // the local session.
        try AuthKeychain.delete()

        // Invalidate all operations belonging
        // to the previous session.
        sessionGeneration = UUID()

        refreshTask?.cancel()
        refreshTask = nil

        refreshRequiresNewLogin = false

        currentUser = nil
        hasStoredSession = false
        storedEmail = nil

        sessionState = .unauthenticated

        // Revoke the server-side session.
        // Local logout remains effective even if
        // the network request fails.
        if let storedSession {

            try await APIClient.shared.logout(
                refreshToken: storedSession.refreshToken
            )
        }
    }

    
    private func ensureSessionGeneration(
        _ generation: UUID
    ) throws {
        guard sessionGeneration == generation else {
            throw AuthSessionManagerError.sessionChanged
        }
    }
    
    func refreshSession() async throws -> String {

        guard !isAcquiringLoginTokens else {
            throw AuthSessionManagerError.loginAlreadyInProgress
        }
        
        guard !isLoggingOut else {
            throw AuthSessionManagerError.logoutAlreadyInProgress
        }

        if let refreshTask {
            return try await refreshTask.value
        }

        guard !refreshRequiresNewLogin else {
            throw AuthSessionManagerError.refreshRequiresNewLogin
        }

        guard let session = try AuthKeychain.load() else {
            throw AuthSessionManagerError.noStoredSession
        }

        guard !session.hasPendingRefresh else {
            sessionState = .requiresNewLogin
            throw AuthSessionManagerError.refreshRequiresNewLogin
        }

        let generation = sessionGeneration

        let task = Task<String, Error> { @MainActor in

            defer {
                if self.sessionGeneration == generation {
                    self.refreshTask = nil
                }
            }

            // Persist the pending refresh before contacting the server.
            // If this fails, no refresh request has been sent.
            try self.ensureSessionGeneration(generation)
            try AuthKeychain.markRefreshStarted(session)

            do {

                let tokens = try await APIClient.shared.refreshSession(
                    refreshToken: session.refreshToken
                )

                try self.ensureSessionGeneration(generation)

                try AuthKeychain.save(
                    email: session.email,
                    tokens: tokens
                )

                self.hasStoredSession = true
                self.storedEmail = session.email
                self.refreshRequiresNewLogin = false

                return tokens.accessToken

            } catch {

                if self.sessionGeneration == generation {

                    // The server may have already rotated the token.
                    // Never retry an uncertain refresh automatically.
                    self.refreshRequiresNewLogin = true
                    self.sessionState = .requiresNewLogin
                }

                throw error
            }
        }

        refreshTask = task

        return try await task.value
    }

    
    func validAccessToken() async throws -> String {

        guard !isAcquiringLoginTokens else {
            throw AuthSessionManagerError.loginAlreadyInProgress
        }
        
        guard !isLoggingOut else {
            throw AuthSessionManagerError.logoutAlreadyInProgress
        }

        if let refreshTask {
            return try await refreshTask.value
        }

        guard !refreshRequiresNewLogin else {
            throw AuthSessionManagerError.refreshRequiresNewLogin
        }

        guard let session = try AuthKeychain.load() else {
            throw AuthSessionManagerError.noStoredSession
        }
        
        guard !session.hasPendingRefresh else {
            throw AuthSessionManagerError.refreshRequiresNewLogin
        }

        if session.shouldRefreshAccessToken {
            return try await refreshSession()
        }

        return session.accessToken
    }
    
    
    func authorizedRequest<T>(
        _ operation: @MainActor (String) async throws -> T
    ) async throws -> T {

        let generation = sessionGeneration

        try Task.checkCancellation()

        let accessToken = try await validAccessToken()

        try ensureSessionGeneration(generation)
        try Task.checkCancellation()

        // First request using the current access token.
        do {

            let result = try await operation(accessToken)

            try ensureSessionGeneration(generation)
            try Task.checkCancellation()

            return result

        } catch APIError.httpError(401) {

            try ensureSessionGeneration(generation)
            try Task.checkCancellation()
        }

        // Obtain a new token or reuse one refreshed
        // by another concurrent request.
        let retryToken: String

        if let refreshTask {

            retryToken = try await refreshTask.value

        } else {

            guard let session = try AuthKeychain.load() else {
                throw AuthSessionManagerError.noStoredSession
            }

            if session.accessToken != accessToken {

                retryToken = try await validAccessToken()

            } else {

                retryToken = try await refreshSession()
            }
        }

        try ensureSessionGeneration(generation)
        try Task.checkCancellation()

        // Retry the original request exactly once.
        do {

            let result = try await operation(retryToken)

            try ensureSessionGeneration(generation)
            try Task.checkCancellation()

            return result

        } catch APIError.httpError(401) {

            try ensureSessionGeneration(generation)
            try Task.checkCancellation()

            refreshRequiresNewLogin = true
            sessionState = .requiresNewLogin

            throw AuthSessionManagerError.refreshRequiresNewLogin
        }
    }


    private func updateSessionState(after error: Error) {

        if refreshRequiresNewLogin {

            sessionState = .requiresNewLogin

            return
        }

        switch error {

        case AuthSessionManagerError.noStoredSession:

            sessionState = .unauthenticated

        case AuthSessionManagerError.refreshRequiresNewLogin:

            sessionState = .requiresNewLogin

        case APIError.httpError(401):

            sessionState = .requiresNewLogin

        case is URLError:

            sessionState = .connectionUnavailable

        case APIError.httpError(let statusCode)
            where statusCode == 429 ||
                  (500...599).contains(statusCode):

            sessionState = .connectionUnavailable

        default:

            sessionState = .restorationFailed
        }
    }
    
    func loadCurrentUser() async throws {

        guard !isLoadingCurrentUser else {
            throw AuthSessionManagerError.profileLoadAlreadyInProgress
        }

        guard !isAcquiringLoginTokens else {
            throw AuthSessionManagerError.loginAlreadyInProgress
        }
        
        guard !isLoggingOut else {
            throw AuthSessionManagerError.logoutAlreadyInProgress
        }

        let generation = sessionGeneration

        isLoadingCurrentUser = true

        defer {
            isLoadingCurrentUser = false
        }

        do {

            guard let session = try AuthKeychain.load() else {

                currentUser = nil
                hasStoredSession = false
                storedEmail = nil

                throw AuthSessionManagerError.noStoredSession
            }

            hasStoredSession = true
            storedEmail = session.email

            let user = try await authorizedRequest { accessToken in

                try await APIClient.shared.getCurrentUser(
                    accessToken: accessToken
                )
            }

            try ensureSessionGeneration(generation)

            currentUser = user

            sessionState = .authenticated

        } catch {

            if sessionGeneration == generation {

                currentUser = nil

                updateSessionState(after: error)
            }

            throw error
        }
    }

    func inspectStoredSession() throws {

        let session = try AuthKeychain.load()

        hasStoredSession = session != nil
        storedEmail = session?.email
    }
    
    func restoreSession() async {

        guard !isRestoringSession,
              !isLoggingIn,
              !isLoadingCurrentUser,
              !isCompletingOnboarding,
              refreshTask == nil else {

            return
        }

        guard sessionState != .authenticated,
              sessionState != .requiresNewLogin else {

            return
        }
        
        guard !isLoggingOut else {
            return
        }

        isRestoringSession = true

        sessionState = .restoring

        defer {
            isRestoringSession = false
        }

        do {

            try await loadCurrentUser()

        } catch {

            // The session state has already been updated
            // by loadCurrentUser().
        }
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
        
        guard !isLoggingOut else {
            throw AuthSessionManagerError.logoutAlreadyInProgress
        }

        let normalizedName = displayName
            .trimmingCharacters(in: .whitespacesAndNewlines)

        let normalizedCountryCode = countryCode
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()

        let generation = sessionGeneration

        isCompletingOnboarding = true

        defer {
            isCompletingOnboarding = false
        }

        do {

            try await authorizedRequest { accessToken in

                try await APIClient.shared.completeOnboarding(
                    displayName: normalizedName,
                    countryOfOriginCode: normalizedCountryCode,
                    accessToken: accessToken
                )
            }

        } catch {

            try ensureSessionGeneration(generation)

            let shouldCheckProfile: Bool

            switch error {

            case APIError.httpError(409):
                shouldCheckProfile = true

            case is URLError:
                shouldCheckProfile = true

            default:
                shouldCheckProfile = false
            }

            if shouldCheckProfile {

                let latest = try? await authorizedRequest { accessToken in

                    try await APIClient.shared.getCurrentUser(
                        accessToken: accessToken
                    )
                }

                try ensureSessionGeneration(generation)

                if let latest,
                   latest.onboardingCompleted,
                   latest.displayName == normalizedName,
                   latest.countryOfOriginCode == normalizedCountryCode {

                    currentUser = latest

                    return
                }
            }

            throw error
        }

        try ensureSessionGeneration(generation)

        let updatedUser = try await authorizedRequest { accessToken in

            try await APIClient.shared.getCurrentUser(
                accessToken: accessToken
            )
        }

        try ensureSessionGeneration(generation)

        guard updatedUser.onboardingCompleted else {
            throw APIError.invalidResponse
        }

        currentUser = updatedUser
    }
}
