//
//  RegisterRequest.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 28/10/2026.
//

import Foundation

struct RegisterRequest: Encodable {
    let email: String
    let password: String
    let displayName: String
}

struct RegistrationAcceptedResponse: Decodable {
    let message: String
}
