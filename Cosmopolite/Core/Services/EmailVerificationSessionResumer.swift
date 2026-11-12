//
//  EmailVerificationSessionResumer.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 02/11/2026.
//

import Foundation

enum VerificationResumeError: Error {
    case missingCredentials
    case unexpectedResponse
}

enum EmailVerificationSessionResumer {
    
    @MainActor
    static func resume(email: String, password: String) async throws {
        let normalizedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !normalizedEmail.isEmpty, !password.isEmpty else {
            throw VerificationResumeError.missingCredentials
        }
        
        let response = try await APIClient.shared.resumeVerification(email: normalizedEmail, password: password)
        
        guard response.emailConfirmationRequired else {
            try? VerificationKeychain.delete()
            throw VerificationResumeError.unexpectedResponse
        }
        
        do {
            try VerificationKeychain.save(email: normalizedEmail, token: response.verificationToken, expiresAtUtc: response.expiresAtUtc)
        } catch {
            try? VerificationKeychain.delete()
            throw error
        }
    }
}
