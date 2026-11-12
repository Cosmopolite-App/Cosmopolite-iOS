//
//  PasswordStrengthEvaluator.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 29/10/2026.
//

import Foundation

struct PasswordStrengthEvaluator {
    enum StrengthLevel: Int {
        case veryWeak = 0
        case weak = 1
        case medium = 2
        case strong = 3
        case veryStrong = 4
    }
    
    static func calculateEntropy(for password: String) -> Double {
        
        guard !password.isEmpty else { return 0 }
        
        let length = Double(password.count)
        var poolSize: Double = 0
        
        if password.rangeOfCharacter(from: .lowercaseLetters) != nil { poolSize += 26 }
        if password.rangeOfCharacter(from: .uppercaseLetters) != nil { poolSize += 26 }
        if password.rangeOfCharacter(from: .decimalDigits) != nil { poolSize += 10 }
        
        let specialCharacters = CharacterSet.alphanumerics.inverted
        if password.rangeOfCharacter(from: specialCharacters) != nil { poolSize += 33 }
        
        guard poolSize > 0 else { return 0 }
        
        return length * log2(poolSize)
    }
    
    static func grade(for entropy: Double) -> StrengthLevel {
        switch entropy {
            case ..<28: return .veryWeak
            case 28..<35: return .weak
            case 35..<60: return .medium
            case 60..<128: return .strong
            default: return .veryStrong
        }
    }
    
    static func gradeText(for grade: StrengthLevel) -> String {
        switch grade {
        case .veryWeak: return String(localized: "Very weak")
        case .weak: return String(localized: "Weak")
        case .medium: return String(localized: "Medium")
        case .strong: return String(localized: "Strong")
        default: return String(localized: "Very strong")
        }
    }
}
