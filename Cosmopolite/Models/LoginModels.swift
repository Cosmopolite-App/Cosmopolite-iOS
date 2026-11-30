//
//  LoginModels.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 08/11/2026.
//

import Foundation

struct LoginRequest: Encodable, Sendable {
    let email: String
    let password: String
    
    let deviceName: String?
    let platform: String
    let operatingSystem: String?
    let appVersion: String?
}

struct AuthTokensResponse: Decodable, Sendable {
    let tokenType: String
    let accessToken: String
    let expiresIn: Int64
    let refreshToken: String
}

struct RefreshSessionRequest: Encodable, Sendable {
    let refreshToken: String
}
