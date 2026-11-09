//
//  File.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 01/11/2026.
//

import Foundation

struct ResumeVerificationRequest: Encodable {
    let email: String
    let password: String
}

struct ResumeVerificationResponse: Decodable {
    let verificationToken: String
    let expiresAtUtc: String
    let emailConfirmationRequired: Bool
}
