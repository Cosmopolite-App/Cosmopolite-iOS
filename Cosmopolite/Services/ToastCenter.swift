//
//  ToastCenter.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 08/11/2026.
//

import SwiftUI
import Combine

struct ToastItem: Identifiable {
    let id = UUID()
    let message: String
    let style: CosmopoliteMessageStyle
    let owner: UUID?
}

@MainActor
final class ToastCenter: ObservableObject {
    
    @Published private(set) var current: ToastItem?
    
    private var dismissTask: Task<Void, Never>?
    
    func show(
        _ message: String,
        style: CosmopoliteMessageStyle = .info,
        owner: UUID? = nil,
        duration: Duration? = .seconds(4)
    ) {
        dismissTask?.cancel()
        dismissTask = nil
        
        let toast = ToastItem(
            message: message,
            style: style,
            owner: owner
        )
        
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            current = toast
        }
        
        guard let duration else {
            return
        }
        
        dismissTask = Task {
            do {
                try await Task.sleep(for: duration)
            } catch {
                return
            }
            
            dismiss(ifCurrentID: toast.id)
        }
    }
    
    func dismiss() {
        dismissTask?.cancel()
        dismissTask = nil
        
        withAnimation(.easeOut(duration: 0.25)) {
            current = nil
        }
    }
    
    func dismiss(for owner: UUID) {
        guard current?.owner == owner else {
            return
        }
        
        dismiss()
    }
    
    private func dismiss(ifCurrentID id: UUID) {
        guard current?.id == id else {
            return
        }
        dismiss()
    }
}
