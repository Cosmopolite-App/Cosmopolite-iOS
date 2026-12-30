//
//  CosmopoliteApp.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 18/10/2026.
//

import SwiftUI
import Combine

private enum AuthRoute: Hashable {
    case emailVerification(String)
}

struct CompletedEmailVerification: Equatable {
    let id = UUID()
    let email: String
}

@MainActor
final class AuthNavigationCoordinator: ObservableObject {

    @Published private(set) var completedVerification: CompletedEmailVerification?

    func emailVerified(_ email: String) {
        completedVerification = CompletedEmailVerification(
            email: email.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    func clearCompletedVerification() {
        completedVerification = nil
    }
}

@main
struct CosmopoliteApp: App {
    
    @StateObject private var authNavigation = AuthNavigationCoordinator()
    @State private var authNavigationID = UUID()
    
    @State private var navigationPath: [AuthRoute] = []
    @State private var didCheckVerificationSession = false
    @State private var didRestoreAuthSession = false
    @State private var showRestorationError = false
    
    @StateObject private var toastCenter = ToastCenter()
    @StateObject private var authSession = AuthSessionManager()
    
    var body: some Scene {
        WindowGroup {
            ZStack(alignment: .top) {
                
                Group {
                    switch authSession.sessionState {

                    case .restoring:

                        ProgressView()
                            .tint(AppTheme.primary)
                            .frame(
                                maxWidth: .infinity,
                                maxHeight: .infinity
                            )

                    case .authenticated:

                        if let user = authSession.currentUser {

                            NavigationStack {

                                if user.onboardingCompleted {

                                    HomeView()

                                } else {

                                    NameCountryView()
                                }
                            }

                        } else {

                            ProgressView()
                                .tint(AppTheme.primary)
                        }

                    case .unauthenticated, .requiresNewLogin:

                        NavigationStack(path: $navigationPath) {

                            LoginView()
                                .navigationDestination(for: AuthRoute.self) { route in

                                    switch route {

                                    case .emailVerification(let email):

                                        EMailVerificationView(email: email)
                                    }
                                }
                        }
                        .id(authNavigationID)

                    case .connectionUnavailable, .restorationFailed:

                        sessionRestorationErrorView
                    }
                }
                .zIndex(0)


                if let toast = toastCenter.current {
                    Button {
                        toastCenter.dismiss()
                    } label: {
                        CosmopoliteMessage(
                            message: toast.message,
                            style: toast.style
                        )
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .transition(
                        .move(edge: .top)
                        .combined(with: .opacity)
                    )
                    .zIndex(10)
                }
            }
            .environmentObject(toastCenter)
            .environmentObject(authSession)
            .environmentObject(authNavigation)
            .onChange(of: authNavigation.completedVerification) { _, event in
                guard event != nil else {
                    return
                }

                navigationPath.removeAll()
                authNavigationID = UUID()
            }
            .task {
                guard !didRestoreAuthSession else {
                    return
                }
                
                didRestoreAuthSession = true
                
                await restoreStartupSession()
            }
            .alert(
                "Verification unavailable",
                isPresented: $showRestorationError
            ) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Unable to restore your verification session. Please try again.")
            }
        }
    }
    
    private var sessionRestorationErrorView: some View {

        VStack(spacing: 20) {

            Image(systemName: "exclamationmark.circle")
                .font(.system(size: 44))
                .foregroundStyle(AppTheme.primary)

            if authSession.sessionState == .connectionUnavailable {

                Text(
                    "Unable to connect to the server. Check your internet connection."
                )
                .multilineTextAlignment(.center)

            } else {

                Text(
                    "Unable to process your request right now. Please try again later."
                )
                .multilineTextAlignment(.center)
            }

            AppPrimaryButton("Try again") {

                Task {
                    await restoreStartupSession()
                }
            }
        }
        .padding(24)
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity
        )
    }
    
    @MainActor
    private func restoreStartupSession() async {

        await authSession.restoreSession()

        if authSession.sessionState == .unauthenticated {

            restoreVerificationSession()
        }
    }
    
    @MainActor
    private func restoreVerificationSession() {
        guard !didCheckVerificationSession else {
            return
        }
        
        didCheckVerificationSession = true
        
        do {
            guard let session = try VerificationKeychain.load() else {
                return
            }
            
            navigationPath.append(.emailVerification(session.email))
        } catch {
            showRestorationError = true
        }
    }
}
