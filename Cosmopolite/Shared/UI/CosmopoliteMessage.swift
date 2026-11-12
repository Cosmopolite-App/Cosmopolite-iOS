//
//  CosmopoliteMessage.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 08/11/2026.
//

import SwiftUI

enum CosmopoliteMessageStyle {
    case success
    case error
    case warning
    case info
    
    var icon: String {
        switch self {
        case .success:
            return "checkmark.circle.fill"
        case .error:
            return "xmark.circle.fill"
        case .warning:
            return "exclamationmark.triangle.fill"
        case .info:
            return "info.circle.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .success:
            return Color("MainColor")
        case .error:
            return Color.red
        case .warning:
            return Color.orange
        case .info:
            return Color("MainColorLight")
        }
    }
}

struct CosmopoliteMessage: View {
    
    let message: String
    let style: CosmopoliteMessageStyle
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: style.icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(style.color)
                .accessibilityHidden(true)
            
            Text(message)
                .font(.footnote)
                .foregroundStyle(Color("MainColor"))
                .fixedSize(horizontal: false, vertical: true)
            
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(uiColor: .systemBackground))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(style.color.opacity(0.08))
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .stroke(style.color.opacity(0.25), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 5)
        .accessibilityElement(children: .combine)
    }
}
