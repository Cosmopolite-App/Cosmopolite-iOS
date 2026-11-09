//
//  RegisterView.swift
//  Cosmopolite
//
//  Created by Jakub Gardynik on 28/10/2026.
//


import SwiftUI

struct RegisterView: View {
    
    @EnvironmentObject private var toastCenter: ToastCenter
    @Environment(\.dismiss) private var dismiss
    
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isPasswordVisible = false
    @State private var passwordEntropy = 0.0
    
    @State private var isRegistering = false
    
    @State private var showEmailVerification = false
    @State private var registeredEmail = ""
    
    @State private var toastOwner = UUID()
    
    private var coloredRectangles: Int {
        guard !password.isEmpty else { return 0 }
        
        return PasswordStrengthEvaluator.grade(for: passwordEntropy).rawValue + 1
    }
    
    private var passwordRequirements: [(title: String, isValid: Bool)] {
        [
            (String(localized: "At least 8 characters"), PasswordValidator.hasEightSigns(for: password)),
            (String(localized: "One uppercase letter"), PasswordValidator.hasUppercase(for: password)),
            (String(localized: "One lowercase letter"), PasswordValidator.hasLowercase(for: password)),
            (String(localized: "One number"), PasswordValidator.hasDigit(for: password))
        ]
    }
    
    private var bothPasswordsSame: Bool {
        !password.isEmpty &&
        !confirmPassword.isEmpty &&
        password == confirmPassword
    }
    
    private var passwordsMismatch: Bool {
        !password.isEmpty &&
        !confirmPassword.isEmpty &&
        !bothPasswordsSame
    }
    
    private var isEmailValid: Bool {
        EmailValidator.isValid(for: email)
    }

    
    var body: some View {
        ZStack {
            Color("MainBackground").ignoresSafeArea()
            
            GeometryReader { geometry in
                ScrollView {
                    VStack {
                        VStack (spacing: 8){
                            Text("Create an account")
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundStyle(Color("MainColor"))
                            
                            Text("Your journey starts here.")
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
                                    .textContentType(.newPassword)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .onChange(of: password) { oldValue, newValue in passwordEntropy = PasswordStrengthEvaluator.calculateEntropy(for: newValue) }
                                    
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
                            }
                            
                            HStack {
                                ForEach(0..<5, id: \.self) { index in
                                    RoundedRectangle(cornerRadius: 99)
                                        .fill(index < coloredRectangles ? Color("MainColorLight") : Color.white)
                                        .frame(height: 8)
                                }
                            }
                            
                            Group {
                                password.isEmpty ? Text("Password strength") : Text(PasswordStrengthEvaluator.gradeText(for: PasswordStrengthEvaluator.grade(for: passwordEntropy)))
                            }
                            .font(.footnote)
                            .foregroundStyle(Color("MainColorLight"))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            
                            VStack(spacing: 8) {
                                ForEach(passwordRequirements.indices, id: \.self) { index in
                                    HStack {
                                        Image(systemName: passwordRequirements[index].isValid ? "checkmark.circle" : "circle")
                                        
                                        Text(passwordRequirements[index].title)
                                    }
                                    .font(.footnote)
                                    .foregroundStyle(passwordRequirements[index].isValid ? Color("MainColor") : Color("MainColorLight"))
                                    .frame(maxWidth: .infinity, alignment: .init(horizontal: .leading, vertical: .center))
                                    
                                }
                            }
                            
                            VStack(spacing: 4) {
                                Text("Confirm password")
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .foregroundStyle(Color("MainColor"))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                
                                Group {
                                    if isPasswordVisible {
                                        TextField("", text: $confirmPassword, prompt: Text("Repeat your password").foregroundStyle(Color("AdditionalColor")))
                                    } else {
                                        SecureField("", text: $confirmPassword, prompt: Text("Repeat your password")
                                            .foregroundStyle(Color("AdditionalColor")))
                                    }
                                }
                                .textContentType(.newPassword)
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
                                        .stroke(passwordsMismatch ? Color.red : Color("AdditionalColor"), lineWidth: 2)
                                )
                                
                                if passwordsMismatch {
                                    HStack {
                                        Image(systemName: "exclamationmark.circle")
                                        
                                        Text("Passwords do not match")
                                    }
                                    .font(.footnote)
                                    .foregroundStyle(Color.red)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                }
                            }
                            .padding(.vertical, 12)
                            }
                        
                        VStack(spacing: 12) {
                            Button {
                                Task {
                                    await registerAccount()
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    if isRegistering {
                                        ProgressView().tint(.white)
                                    }
                                    
                                    Text(isRegistering ? "Creating account..." : "Create account")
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
                            .disabled(!isEmailValid || !bothPasswordsSame || !PasswordValidator.fullyValidated(for: password) || isRegistering)
                            
                            HStack {
                                Text("Already have an account?")
                                    .foregroundStyle(Color("MainColorLight"))
                                
                                Button {
                                    dismiss()
                                } label: {
                                    Text("Log in")
                                        .fontWeight(.bold)
                                        .underline(true)
                                        .foregroundStyle(Color("MainColor"))
                                }
                            }
                            .font(.body)
                            
                            VStack(spacing: 8) {
                                Text("By continuing you agree to our")
                                
                                HStack {
                                    Button {
                                        
                                    } label: {
                                        Text("Terms of Service")
                                            .underline()
                                            .foregroundStyle(Color("MainColor"))
                                    }
                                    
                                    Text("and")
                                    
                                    Button {
                                        
                                    } label: {
                                        Text("Privacy Policy")
                                            .underline()
                                            .foregroundStyle(Color("MainColor"))
                                    }
                                }
                            }
                            .font(.footnote)
                            .foregroundStyle(Color("MainColorLight"))
                        }
                    }
                    .frame(maxWidth: 480)
                    .frame(maxWidth: .infinity)
                    .frame(
                        minHeight: max(0,geometry.size.height - 48))
                    .padding(24)
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onDisappear {
            toastCenter.dismiss(for: toastOwner)
        }
        .navigationDestination(isPresented: $showEmailVerification) {
            EMailVerificationView(email: registeredEmail)
        }
    }
    
    @MainActor
    private func registerAccount() async {

        guard !isRegistering,
              isEmailValid,
              bothPasswordsSame,
              PasswordValidator.fullyValidated(for: password) else {
            return
        }

        isRegistering = true

        defer {
            isRegistering = false
        }

        let normalizedEmail = email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        let request = RegisterRequest(
            email: normalizedEmail,
            password: password,
            displayName: normalizedEmail
        )

        do {
            _ = try await APIClient.shared.register(request)

            password = ""
            confirmPassword = ""

            do {
                let response = try await APIClient.shared.resumeVerification(
                    email: normalizedEmail,
                    password: request.password
                )

                guard response.emailConfirmationRequired else {
                    throw APIError.invalidResponse
                }

                try VerificationKeychain.save(
                    email: normalizedEmail,
                    token: response.verificationToken,
                    expiresAtUtc: response.expiresAtUtc
                )

                registeredEmail = normalizedEmail
                showEmailVerification = true

            } catch {
                toastCenter.show(
                    String(localized: "Check your inbox for instructions to continue."),
                    style: .info,
                    owner: toastOwner,
                    duration: .seconds(5)
                )
            }

        } catch let error as APIError {

            switch error {
            case .httpError(429):
                toastCenter.show(
                    String(localized: "Too many requests. Try again in a few minutes."),
                    style: .warning,
                    owner: toastOwner,
                    duration: nil
                )

            case .httpError(400):
                toastCenter.show(
                    String(localized: "Check your email and password"),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )

            default:
                toastCenter.show(
                    String(localized: "Registration could not be completed. Please try again."),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )
            }

        } catch {
            toastCenter.show(
                String(localized: "Unable to complete registration. Please check your connection."),
                style: .error,
                owner: toastOwner,
                duration: nil
            )
        }
    }

}

#Preview {
    RegisterView()
        .environmentObject(ToastCenter())
}
