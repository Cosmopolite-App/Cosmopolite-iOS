import SwiftUI

struct RegisterView: View {

    // MARK: - Dependencies

    @EnvironmentObject private var toastCenter: ToastCenter
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    @State private var isPasswordVisible = false
    @State private var isRegistering = false

    @State private var showEmailVerification = false
    @State private var registeredEmail = ""

    @State private var toastOwner = UUID()

    // MARK: - Validation

    private var isEmailValid: Bool {
        EmailValidator.isValid(for: email)
    }

    private var bothPasswordsSame: Bool {
        !password.isEmpty
            && !confirmPassword.isEmpty
            && password == confirmPassword
    }

    private var passwordsMismatch: Bool {
        !password.isEmpty
            && !confirmPassword.isEmpty
            && !bothPasswordsSame
    }

    private var canRegister: Bool {
        isEmailValid
            && bothPasswordsSame
            && PasswordValidator.fullyValidated(for: password)
            && !isRegistering
    }

    // MARK: - Password Strength

    private var passwordEntropy: Double {
        PasswordStrengthEvaluator.calculateEntropy(
            for: password
        )
    }

    private var passwordGrade: PasswordStrengthEvaluator.StrengthLevel {
        PasswordStrengthEvaluator.grade(
            for: passwordEntropy
        )
    }

    private var coloredRectangles: Int {
        guard !password.isEmpty else {
            return 0
        }

        return passwordGrade.rawValue + 1
    }

    private var passwordRequirements: [(title: String, isValid: Bool)] {
        [
            (
                String(localized: "At least 8 characters"),
                PasswordValidator.hasEightSigns(for: password)
            ),
            (
                String(localized: "One uppercase letter"),
                PasswordValidator.hasUppercase(for: password)
            ),
            (
                String(localized: "One lowercase letter"),
                PasswordValidator.hasLowercase(for: password)
            ),
            (
                String(localized: "One number"),
                PasswordValidator.hasDigit(for: password)
            )
        ]
    }

    private var registerButtonTitle: LocalizedStringKey {
        isRegistering
            ? "Creating account..."
            : "Create account"
    }

    // MARK: - Body

    var body: some View {
        AppScreen {
            header
        } content: {
            form
        } footer: {
            footer
        }
        .navigationBarBackButtonHidden(true)
        .navigationDestination(
            isPresented: $showEmailVerification
        ) {
            EMailVerificationView(email: registeredEmail)
        }
        .onDisappear {
            toastCenter.dismiss(for: toastOwner)
        }
    }

    // MARK: - Header

    private var header: some View {
        AppScreenHeader(
            title: "Create an account",
            subtitle: "Your journey starts here."
        )
    }

    // MARK: - Form

    private var form: some View {
        VStack(
            alignment: .leading,
            spacing: AppTheme.sectionSpacing
        ) {
            emailField

            passwordField

            passwordStrengthSection

            confirmPasswordField
        }
    }

    // MARK: - Email Field

    private var emailField: some View {
        AppFormField("Email") {
            TextField(
                "",
                text: $email,
                prompt: Text("Enter your email")
                    .foregroundStyle(AppTheme.secondary)
            )
            .textContentType(.emailAddress)
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .appFieldStyle(
                isError: !email.isEmpty && !isEmailValid
            )

            if !email.isEmpty && !isEmailValid {
                Label(
                    "Please enter a valid email address",
                    systemImage: "exclamationmark.circle"
                )
                .font(.footnote)
                .foregroundStyle(.red)
            }
        }
    }

    // MARK: - Password Field

    private var passwordField: some View {
        AppFormField("Password") {
            HStack(spacing: 8) {
                Group {
                    if isPasswordVisible {
                        TextField(
                            "",
                            text: $password,
                            prompt: Text("Enter your password")
                                .foregroundStyle(AppTheme.secondary)
                        )
                    } else {
                        SecureField(
                            "",
                            text: $password,
                            prompt: Text("Enter your password")
                                .foregroundStyle(AppTheme.secondary)
                        )
                    }
                }
                .textContentType(.newPassword)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()

                Button {
                    isPasswordVisible.toggle()
                } label: {
                    Image(
                        systemName: isPasswordVisible
                            ? "eye.slash"
                            : "eye"
                    )
                    .foregroundStyle(AppTheme.secondary)
                    .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    isPasswordVisible
                        ? "Hide password"
                        : "Show password"
                )
            }
            .appFieldStyle()
        }
    }

    // MARK: - Password Strength Section

    private var passwordStrengthSection: some View {
        VStack(alignment: .leading, spacing: 8) {

            // Strength indicator

            HStack(spacing: 6) {
                ForEach(0..<5, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 99)
                        .fill(
                            index < coloredRectangles
                                ? AppTheme.secondary
                                : Color.white
                        )
                        .frame(height: 8)
                }
            }

            // Strength label

            Group {
                if password.isEmpty {
                    Text("Password strength")
                } else {
                    Text(
                        PasswordStrengthEvaluator.gradeText(
                            for: passwordGrade
                        )
                    )
                }
            }
            .font(.footnote)
            .foregroundStyle(AppTheme.secondary)

            // Requirements

            VStack(alignment: .leading, spacing: 8) {
                ForEach(
                    passwordRequirements.indices,
                    id: \.self
                ) { index in

                    let requirement = passwordRequirements[index]

                    Label {
                        Text(requirement.title)
                    } icon: {
                        Image(
                            systemName: requirement.isValid
                                ? "checkmark.circle"
                                : "circle"
                        )
                    }
                    .font(.footnote)
                    .foregroundStyle(
                        requirement.isValid
                            ? AppTheme.primary
                            : AppTheme.secondary
                    )
                }
            }
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }

    // MARK: - Confirm Password Field

    private var confirmPasswordField: some View {
        AppFormField("Confirm password") {
            Group {
                if isPasswordVisible {
                    TextField(
                        "",
                        text: $confirmPassword,
                        prompt: Text("Repeat your password")
                            .foregroundStyle(AppTheme.secondary)
                    )
                } else {
                    SecureField(
                        "",
                        text: $confirmPassword,
                        prompt: Text("Repeat your password")
                            .foregroundStyle(AppTheme.secondary)
                    )
                }
            }
            .textContentType(.newPassword)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .appFieldStyle(
                isError: passwordsMismatch
            )

            if passwordsMismatch {
                Label(
                    "Passwords do not match",
                    systemImage: "exclamationmark.circle"
                )
                .font(.footnote)
                .foregroundStyle(.red)
            }
        }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: AppTheme.sectionSpacing) {
            AppPrimaryButton(
                registerButtonTitle,
                isLoading: isRegistering,
                isEnabled: canRegister
            ) {
                Task {
                    await registerAccount()
                }
            }

            HStack(spacing: 4) {
                Text("Already have an account?")
                    .foregroundStyle(AppTheme.secondary)

                Button {
                    dismiss()
                } label: {
                    Text("Log in")
                        .fontWeight(.bold)
                        .underline()
                        .foregroundStyle(AppTheme.primary)
                }
                .buttonStyle(.plain)
            }
            .font(.body)

            legalSection
        }
    }

    // MARK: - Legal Section

    private var legalSection: some View {
        VStack(spacing: 8) {
            Text("By continuing you agree to our")

            HStack(spacing: 4) {
                Button {
                    // TODO: Open Terms of Service
                } label: {
                    Text("Terms of Service")
                        .underline()
                        .foregroundStyle(AppTheme.primary)
                }

                Text("and")

                Button {
                    // TODO: Open Privacy Policy
                } label: {
                    Text("Privacy Policy")
                        .underline()
                        .foregroundStyle(AppTheme.primary)
                }
            }
        }
        .font(.footnote)
        .foregroundStyle(AppTheme.secondary)
        .multilineTextAlignment(.center)
    }

    // MARK: - Actions

    @MainActor
    private func registerAccount() async {
        guard canRegister else {
            return
        }

        toastCenter.dismiss(for: toastOwner)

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
                let response =
                    try await APIClient.shared.resumeVerification(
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
                    String(
                        localized: "Check your inbox for instructions to continue."
                    ),
                    style: .info,
                    owner: toastOwner,
                    duration: .seconds(5)
                )
            }

        } catch let error as APIError {
            switch error {
            case .httpError(429):
                toastCenter.show(
                    String(
                        localized: "Too many requests. Try again in a few minutes."
                    ),
                    style: .warning,
                    owner: toastOwner,
                    duration: nil
                )

            case .httpError(400):
                toastCenter.show(
                    String(
                        localized: "Check your email and password"
                    ),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )

            default:
                toastCenter.show(
                    String(
                        localized: "Registration could not be completed. Please try again."
                    ),
                    style: .error,
                    owner: toastOwner,
                    duration: nil
                )
            }

        } catch {
            toastCenter.show(
                String(
                    localized: "Unable to complete registration. Please check your connection."
                ),
                style: .error,
                owner: toastOwner,
                duration: nil
            )
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        RegisterView()
    }
    .environmentObject(ToastCenter())
}
