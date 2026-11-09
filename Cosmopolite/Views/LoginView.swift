//
//  SwiftUIView.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 03/11/2026.
//

import SwiftUI

struct LoginView: View {
    
    @EnvironmentObject private var authSession: AuthSessionManager
    @EnvironmentObject private var toastCenter: ToastCenter
    @EnvironmentObject private var authNavigation: AuthNavigationCoordinator
    
    @State private var toastOwner = UUID()
    
    @State private var email = ""
    @State private var password = ""
    @State private var isPasswordVisible = false
    
    
    private var isEmailValid: Bool {
        EmailValidator.isValid(for: email)
    }
    
    private var canLogIn: Bool {
        isEmailValid && !password.isEmpty && !authSession.isLoggingIn
    }
    
    var body: some View {
        ZStack {
            Color("MainBackground").ignoresSafeArea()
            
            VStack {
                Spacer()
                
                VStack(spacing: 8) {
                    Text("cosmopolite.")
                        .font(.system(size: 48, design: .rounded))
                        .fontWeight(.bold)
                        .foregroundStyle(Color("MainColor"))
                    
                    Text("Make the world your story.")
                        .font(.title3)
                        .foregroundStyle(Color("MainColorLight"))
                }
                
                VStack(spacing: 12) {
                    Spacer()
                    
                    VStack(spacing: 4) {
                        Text("Email")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(Color("MainColor"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        TextField("", text: $email, prompt: Text("Enter your email").foregroundStyle(Color("AdditionalColor")))
                            .textContentType(.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.body)
                            .foregroundStyle(Color("MainColor"))
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.white)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(!email.isEmpty && !isEmailValid ? Color.red : Color("AdditionalColor"), lineWidth: 2)
                            )
                        
                        if !email.isEmpty && !isEmailValid {
                            HStack {
                                Image(systemName: "exclamationmark.circle")
                                
                                Text("Please enter a valid email address")
                            }
                            .font(.footnote)
                            .foregroundStyle(Color.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    
                    VStack(spacing: 4) {
                        Text("Password")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(Color("MainColor"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        HStack {
                            Group {
                                if isPasswordVisible {
                                    TextField("", text: $password, prompt: Text("Enter your password").foregroundStyle(Color("AdditionalColor")))
                                } else {
                                    SecureField("", text: $password, prompt: Text("Enter your password")
                                        .foregroundStyle(Color("AdditionalColor")))
                                }
                            }
                            .textContentType(.password)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            
                            Button {
                                isPasswordVisible.toggle()
                            } label: {
                                Image(systemName: isPasswordVisible ? "eye.slash" : "eye").foregroundStyle(Color("AdditionalColor"))
                                    .frame(width: 24, height: 24)
                            }
                            .accessibilityLabel(isPasswordVisible ? "Hide password" : "Show password")
                        }
                        .font(.body)
                        .foregroundStyle(Color("MainColor"))
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color.white)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color("AdditionalColor"), lineWidth: 2)
                        )
                        
                        Button {
                            
                        } label: {
                            Text("Forgot password?")
                                .frame(maxWidth: .infinity, alignment: .trailing)
                                .font(.body)
                                .foregroundStyle(Color("MainColorLight"))
                                .underline(true)
                        }
                    }
                    
                    VStack(spacing: 12) {
                        Button {
                            Task {
                                await performLogin()
                            }
                        } label: {
                            Group {
                                if authSession.isLoggingIn {
                                    ProgressView()
                                        .tint(.white)
                                } else {
                                    Text("Log in")
                                        .fontWeight(.bold)
                                }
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
                        .disabled(!canLogIn)
                        
                        HStack {
                            Text("New to cosmopolite?")
                                .foregroundStyle(Color("MainColorLight"))
                            
                            NavigationLink {
                                RegisterView()
                            } label: {
                                Text("Register")
                                    .fontWeight(.bold)
                                    .underline(true)
                                    .foregroundStyle(Color("MainColor"))
                            }
                        }
                        .font(.body)
                    }
                }
            }
            .padding(24)
        }
        .onDisappear {
            toastCenter.dismiss(for: toastOwner)
        }
        .onAppear {
            if let verifiedEmail = authNavigation.completedVerification?.email {
                email = verifiedEmail
            }
        }
    }
    
    
    @MainActor
    private func performLogin() async {

        guard canLogIn else {
            return
        }

        toastCenter.dismiss(for: toastOwner)

        do {
            try await authSession.login(
                email: email,
                password: password
            )

            password = ""
            isPasswordVisible = false
            authNavigation.clearCompletedVerification()

            toastCenter.show(
                String(localized: "Signed in successfully."),
                style: .success,
                owner: toastOwner,
                duration: .seconds(4)
            )

        } catch let error as APIError {

            switch error {

            case .httpError(401):
                toastCenter.show(
                    String(
                        localized: "Unable to sign in. Check your credentials or confirm your email."
                    ),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )

            case .httpError(429):
                toastCenter.show(
                    String(
                        localized: "Too many login attempts. Please try again later."
                    ),
                    style: .warning,
                    owner: toastOwner,
                    duration: nil
                )

            default:
                toastCenter.show(
                    String(
                        localized: "Unable to complete sign in. Please try again."
                    ),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )
            }

        } catch is URLError {

            toastCenter.show(
                String(
                    localized: "Unable to connect to the server. Check your internet connection."
                ),
                style: .error,
                owner: toastOwner,
                duration: nil
            )

        } catch {

            toastCenter.show(
                String(
                    localized: "Unable to complete sign in. Please try again."
                ),
                style: .error,
                owner: toastOwner,
                duration: nil
            )
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthSessionManager())
        .environmentObject(ToastCenter())
        .environmentObject(AuthNavigationCoordinator())
}
