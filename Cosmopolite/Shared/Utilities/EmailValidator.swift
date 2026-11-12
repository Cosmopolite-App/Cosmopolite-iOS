//
//  EmailValidator.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 29/10/2026.
//

import Foundation

struct EmailValidator {

    static func isValid(for email: String) -> Bool {
        let trimmedEmail = email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !trimmedEmail.isEmpty,
              trimmedEmail.count <= 254,
              !trimmedEmail.contains("..") else {
            return false
        }

        let pattern = #"^[^\s@]+@[^\s@.]+(?:\.[^\s@.]+)+$"#

        return trimmedEmail.range(
            of: pattern,
            options: .regularExpression
        ) != nil
    }
}
