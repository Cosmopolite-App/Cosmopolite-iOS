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
}

@MainActor
final class AuthSessionManager: ObservableObject {

    @Published private(set) var isLoggingIn = false
    @Published private(set) var isLoadingCurrentUser = false

    @Published private(set) var hasStoredSession = false
    @Published private(set) var storedEmail: String?

    @Published private(set) var currentUser: CurrentUserResponse?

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

        hasStoredSession = true
        storedEmail = normalizedEmail

        try await loadCurrentUser()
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
            let user = try await APIClient.shared.getCurrentUser(
                accessToken: session.accessToken
            )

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
}
