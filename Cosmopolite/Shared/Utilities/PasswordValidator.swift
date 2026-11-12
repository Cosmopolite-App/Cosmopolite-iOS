//
//  PasswordValidator.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 29/10/2026.
//

import Foundation

struct PasswordValidator {
    static func hasDigit(for password: String) -> Bool {
        guard !password.isEmpty else { return false }
        
        let hasDigit = password.rangeOfCharacter(from: .decimalDigits) != nil
        return hasDigit
    }
    
    static func hasUppercase(for password: String) -> Bool {
        guard !password.isEmpty else { return false }
        
        let hasUppercase = password.rangeOfCharacter(from: .uppercaseLetters) != nil
        return hasUppercase
    }
    
    static func hasLowercase(for password: String) -> Bool {
        guard !password.isEmpty else { return false }
        
        let hasLowercase = password.rangeOfCharacter(from: .lowercaseLetters) != nil
        return hasLowercase
    }
    
    static func hasEightSigns(for password: String) -> Bool {
        guard !password.isEmpty else { return false }
        
        let hasEightSigns = password.count >= 8
        return hasEightSigns
    }
    
    static func fullyValidated(for password: String) -> Bool {
        let fullyValidated = hasDigit(for: password) && hasUppercase(for: password) && hasLowercase(for: password) && hasEightSigns(for: password)
        return fullyValidated
    }
}
