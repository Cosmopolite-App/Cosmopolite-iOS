//
//  EMailVerificationView.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 29/10/2026.
//

import SwiftUI

struct EMailVerificationView: View {
    
    @EnvironmentObject private var authNavigation: AuthNavigationCoordinator
    
    @EnvironmentObject private var toastCenter: ToastCenter
    @State private var toastOwner = UUID()
    
    @State private var verificationCode = ""
    @FocusState private var isCodeFocused: Bool
    
    @State private var isVerificationSessionReady = false
    @State private var isVerifying = false
    @State private var isEmailVerified = false
    @State private var isResendingCocde = false
    
    @State private var showVerificationAlert = false
    @State private var verificationAlertTitle = ""
    @State private var verificationAlertMessage = ""
    
    let email: String
    
    private var digits: [String] {
        verificationCode.map { String($0)}
    }
    
    private var isCodeComplete: Bool {
        verificationCode.count == 6
    }
    
    var body: some View {
        ZStack {
            Color("MainBackground").ignoresSafeArea()
            
            VStack {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "envelope.open.badge.clock.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(Color.white)
                        .frame(width: 112, height: 112)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color("MainColor"))
                        )
                    
                    Text("Verify your email address")
                        .font(.title)
                        .foregroundStyle(Color("MainColor"))
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    
                    Text("We've sent a 6-digit code to")
                        .font(.title3)
                        .foregroundStyle(Color("MainColorLight"))
                        .multilineTextAlignment(.center)
                    
                    Text(email)
                        .font(.title2)
                        .foregroundStyle(Color("MainColor"))
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                    
                }
                
                VStack {
                    Spacer()
                    Text("Enter verification code")
                        .font(.title3)
                        .foregroundStyle(Color("MainColor"))
                        .multilineTextAlignment(.center)
                    
                    ZStack {
                        HStack {
                            ForEach(0..<6, id: \.self) { index in
                                Text(index < digits.count ? digits[index] : "")
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundStyle(Color("MainColor"))
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 65)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(Color.white)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(
                                                isCodeFocused && index == digits.count ? Color("MainColor") : Color("AdditionalColor"), lineWidth: 2
                                            )
                                    )
                            }
                        }
                        .accessibilityHidden(true)
                        
                        TextField("", text: $verificationCode)
                            .keyboardType(.numberPad)
                            .textContentType(.oneTimeCode)
                            .focused($isCodeFocused)
                            .opacity(0)
                            .onChange(of: verificationCode) {
                                _, newValue in let filteredCode = String(newValue.filter { "0123456789".contains($0) }.prefix(6))
                                
                                if verificationCode != filteredCode {
                                    verificationCode = filteredCode
                                }
                            }
                            .accessibilityLabel("Verification code")
                    }
                    .frame(maxWidth: 360)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isCodeFocused = true
                    }
                    
                    Spacer()
                    VStack(spacing: 12) {
                        Button {
                            Task {
                                await verifyMail()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if isVerifying {
                                    ProgressView()
                                }
                                
                                Text(isVerifying ? "Verifying..." : "Verify email")
                            }
                            .frame(maxWidth: .infinity)
                            .font(.body)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.white)
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color("MainColor"))
                            )
                        }
                        .disabled(!isCodeComplete || !isVerificationSessionReady || isVerifying || isResendingCocde || isEmailVerified)
                        
                        VStack(spacing: 8) {
                            Text("Didn't receive the code?")
                            
                            HStack(spacing: 4) {
                                Text("Check spam folder or")
                                
                                Button {
                                    Task {
                                        await resendCode()
                                    }
                                } label: {
                                    HStack(spacing: 4) {
                                        if isResendingCocde {
                                            ProgressView()
                                                .controlSize(.mini)
                                        }
                                        
                                        Text("resend code")
                                            .fontWeight(.bold)
                                            .underline(true)
                                            .foregroundStyle(Color("MainColor"))
                                    }
                                }
                                .disabled(!isVerificationSessionReady || isResendingCocde || isVerifying || isEmailVerified)
                            }
                            
                            Button {
                                
                            } label : {
                                Text("Change email address")
                                    .fontWeight(.bold)
                                    .underline(true)
                                    .foregroundStyle(Color("MainColor"))
                            }
                        }
                        .font(.body)
                        .foregroundStyle(Color("MainColorLight"))
                    }
                }
            }
            .padding(24)
        }
        .task {
            checkVerficationSession()
        }
        .alert(verificationAlertTitle, isPresented: $showVerificationAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verificationAlertMessage)
        }
        .onDisappear {
            toastCenter.dismiss(for: toastOwner)
        }
    }
    
    private func checkVerficationSession() {
        do {
            guard let session = try VerificationKeychain.load() else {
                showSessionUnavailable()
                return
            }
            
            let expectedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            
            let storedEmail = session.email.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard storedEmail.caseInsensitiveCompare(expectedEmail) == .orderedSame, !session.isExpired else {
                showSessionUnavailable()
                return
            }
            
            isVerificationSessionReady = true
        } catch {
            showSessionUnavailable()
        }
    }
    @MainActor
    private func verifyMail() async {
        
        guard isCodeComplete, isVerificationSessionReady, !isVerifying, !isResendingCocde, !isEmailVerified else {
            return
        }
        
        toastCenter.dismiss(for: toastOwner)
        
        isVerifying = true
        defer { isVerifying = false }
        
        isCodeFocused = false
        
        do {
            guard let session = try VerificationKeychain.load()
            else {
                showSessionUnavailable()
                return
            }
            
            let expectedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            
            let storedEmail = session.email.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard storedEmail.caseInsensitiveCompare(expectedEmail) == .orderedSame else {
                showSessionUnavailable()
                return
            }
            
            try await APIClient.shared.confirmEmail(verificationToken: session.verificationToken, code: verificationCode)
            
            isEmailVerified = true
            isVerificationSessionReady = false
            verificationCode = ""

            do {
                try VerificationKeychain.delete()

                toastCenter.show(
                    String(localized: "Email verified. Sign in to continue."),
                    style: .success,
                    duration: .seconds(5)
                )

            } catch {
                toastCenter.show(
                    String(
                        localized: "Email confirmed, but local verification data could not be cleared."
                    ),
                    style: .warning,
                    duration: nil
                )
            }

            authNavigation.emailVerified(email)


        } catch let error as EmailConfirmationFailure {
            switch error {
            case .invalidCode:
                showToast(
                    String(localized: "The code is invalid or already expired. Please check the code and try again."),
                    style: .error,
                    duration: nil
                )
                
            case .invalidSession:
                isVerificationSessionReady = false
                verificationCode = ""
                
                do {
                    try VerificationKeychain.delete()
                    
                    presentVerificationAlert(
                        title: "Verification session unavailable",
                        message: String(localized: "Your verification session is no longer valid. Please start a new verification session.")
                    )
                } catch {
                    presentVerificationAlert(
                        title: "Verification unavailable",
                        message: String(localized: "Your verification session is no longer valid. Please try starting new session later.")
                    )
                }
                
            case .rateLimited(let retryAfterSeconds):
                
                if let seconds = retryAfterSeconds, seconds > 0 {
                    let minutes = (seconds + 59) / 60
                    
                    showToast(
                        String(localized: "Too many attempts. Please try again in approximately \(minutes) min."),
                        style: .warning,
                        duration: nil
                    )
                } else {
                    showToast(
                        String(localized: "Too many attempts. Please wait before trying again."),
                        style: .warning,
                        duration: nil
                    )
                }
            }
        } catch let error as APIError {
            switch error {
            case .httpError(400):
                showToast(
                    String(localized: "The verification request could not be accepted."),
                    style: .error,
                    duration: nil
                )
                
            default:
                showToast(
                    String(localized: "Unable to complete verification. Please try again."),
                    style: .error,
                    duration: nil
                )
            }
        }
        
        catch {
            showToast(
                String(localized: "Unable to complete verification. Please try again."),
                style: .error,
                duration: nil
            )
        }
    }
    
    @MainActor
    private func resendCode() async {
        guard isVerificationSessionReady, !isResendingCocde, !isVerifying, !isEmailVerified else {
            return
        }
        
        toastCenter.dismiss(for: toastOwner)
        
        isResendingCocde = true
        
        defer { isResendingCocde = false }
        
        isCodeFocused = false
        
        do {
            guard let session = try VerificationKeychain.load() else {
                showSessionUnavailable()
                return
            }
            
            let expectedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
            
            let storedEmail = session.email.trimmingCharacters(in: .whitespacesAndNewlines)
            
            guard storedEmail.caseInsensitiveCompare(expectedEmail) == .orderedSame else {
                showSessionUnavailable()
                return
            }
            
            try await APIClient.shared.resendConfirmation(verificationToken: session.verificationToken)
            
            showToast(
                String(localized: "If your account requires confirmation, check your inbox for a verification code."),
                style: .info,
                duration: nil
            )
        } catch let error as APIError {
            switch error {
            case .httpError(429):
                showToast(
                    String(localized: "Too many requests. Please wait before requesting another code."),
                    style: .warning,
                    duration: nil
                )
                
            default:
                showToast(
                    String(localized: "Unable to process your request right now. Please try again later."),
                    style: .error,
                    duration: nil
                )
            }
        } catch {
            showToast(
                String(localized: "Unable to process your request right now. Please try again later."),
                style: .error,
                duration: nil
            )
        }
    }
    
    private func presentVerificationAlert(title: String, message: String) {
        verificationAlertTitle = title
        verificationAlertMessage = message
        showVerificationAlert = true
    }
    
    private func showSessionUnavailable() {
        isVerificationSessionReady = false
        
        presentVerificationAlert(
            title: "Verification unavailable",
            message: String(localized: "We could not access your verification session. Please return and try again.")
        )
    }
    
    @MainActor
    private func showToast(
        _ message: String,
        style: CosmopoliteMessageStyle,
        duration: Duration? = .seconds(5)
    ) {
        toastCenter.show(
            message,
            style: style,
            owner: toastOwner,
            duration: duration
        )
    }
}

#Preview {
    EMailVerificationView(email: "example@mail.com")
}
