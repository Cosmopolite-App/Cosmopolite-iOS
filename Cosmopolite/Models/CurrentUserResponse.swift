//
//  CurrentUserResponse.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 08/11/2026.
//

import Foundation

struct CurrentUserResponse: Decodable, Sendable {
    
    let userId: UUID
    let email: String?
    let emailConfirmed: Bool
    
    let displayName: String
    let countryOfOriginCode: String?
    
    let onboardingCompleted: Bool
    let onboardingCompletedAtUtc: String?
}
