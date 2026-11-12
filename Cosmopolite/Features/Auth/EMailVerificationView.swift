import SwiftUI

struct EMailVerificationView: View {

    // MARK: - Dependencies

    @EnvironmentObject private var authNavigation: AuthNavigationCoordinator
    @EnvironmentObject private var toastCenter: ToastCenter

    // MARK: - Properties

    let email: String

    // MARK: - State

    @State private var toastOwner = UUID()

    @State private var verificationCode = ""
    @FocusState private var isCodeFocused: Bool

    @State private var isVerificationSessionReady = false
    @State private var isVerifying = false
    @State private var isEmailVerified = false
    @State private var isResendingCode = false

    @State private var showVerificationAlert = false
    @State private var verificationAlertTitle = ""
    @State private var verificationAlertMessage = ""

    // MARK: - Computed Properties

    private var digits: [String] {
        verificationCode.map { String($0) }
    }

    private var isCodeComplete: Bool {
        verificationCode.count == 6
    }

    private var canVerify: Bool {
        isCodeComplete
            && isVerificationSessionReady
            && !isVerifying
            && !isResendingCode
            && !isEmailVerified
    }

    private var canResend: Bool {
        isVerificationSessionReady
            && !isResendingCode
            && !isVerifying
            && !isEmailVerified
    }

    private var verifyButtonTitle: LocalizedStringKey {
        isVerifying ? "Verifying..." : "Verify email"
    }

    private var normalizedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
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
        .task {
            checkVerificationSession()
        }
        .alert(
            verificationAlertTitle,
            isPresented: $showVerificationAlert
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verificationAlertMessage)
        }
        .onDisappear {
            toastCenter.dismiss(for: toastOwner)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 8) {
            AppScreenHeader(
                symbol: "envelope.open.badge.clock.fill",
                title: "Verify your email address",
                subtitle: "We've sent a 6-digit code to"
            )

            Text(email)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.primary)
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
        }
    }

    // MARK: - Form

    private var form: some View {
        VStack(spacing: AppTheme.sectionSpacing) {
            Text("Enter verification code")
                .font(.title3)
                .foregroundStyle(AppTheme.primary)
                .multilineTextAlignment(.center)

            verificationCodeField
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Verification Code Field

    private var verificationCodeField: some View {
        ZStack {
            HStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { index in
                    codeDigit(at: index)
                }
            }
            .accessibilityHidden(true)

            TextField("", text: $verificationCode)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused($isCodeFocused)
                .opacity(0.01)
                .onChange(of: verificationCode) {
                    _, newValue in

                    let filteredCode = String(
                        newValue.filter {
                            "0123456789".contains($0)
                        }
                        .prefix(6)
                    )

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
    }

    // MARK: - Code Digit

    private func codeDigit(at index: Int) -> some View {
        Text(index < digits.count ? digits[index] : "")
            .font(.title2)
            .fontWeight(.bold)
            .foregroundStyle(AppTheme.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 64)
            .background(
                Color.white,
                in: RoundedRectangle(
                    cornerRadius: AppTheme.cornerRadius
                )
            )
            .overlay {
                RoundedRectangle(
                    cornerRadius: AppTheme.cornerRadius
                )
                .stroke(
                    isCodeFocused
                        && index == min(digits.count, 5)
                        ? AppTheme.primary
                        : AppTheme.border,
                    lineWidth: 2
                )
            }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: AppTheme.sectionSpacing) {
            AppPrimaryButton(
                verifyButtonTitle,
                isLoading: isVerifying,
                isEnabled: canVerify
            ) {
                Task {
                    await verifyEmail()
                }
            }

            resendSection

            Button {
                // TODO: Change email address
            } label: {
                Text("Change email address")
                    .fontWeight(.bold)
                    .underline()
                    .foregroundStyle(AppTheme.primary)
            }
            .buttonStyle(.plain)
        }
        .font(.body)
    }

    // MARK: - Resend Section

    private var resendSection: some View {
        VStack(spacing: 8) {
            Text("Didn't receive the code?")
                .foregroundStyle(AppTheme.secondary)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 4) {
                    Text("Check spam folder or")
                        .foregroundStyle(AppTheme.secondary)

                    resendButton
                }

                VStack(spacing: 4) {
                    Text("Check spam folder or")
                        .foregroundStyle(AppTheme.secondary)

                    resendButton
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Resend Button

    private var resendButton: some View {
        Button {
            Task {
                await resendCode()
            }
        } label: {
            HStack(spacing: 4) {
                if isResendingCode {
                    ProgressView()
                        .controlSize(.mini)
                }

                Text("resend code")
                    .fontWeight(.bold)
                    .underline()
                    .foregroundStyle(AppTheme.primary)
            }
        }
        .buttonStyle(.plain)
        .disabled(!canResend)
        .opacity(canResend ? 1 : 0.5)
    }

    // MARK: - Session Validation

    private func matchesSession(
        _ session: PendingEmailVerification
    ) -> Bool {
        let storedEmail = session.email.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        return storedEmail.caseInsensitiveCompare(
            normalizedEmail
        ) == .orderedSame
    }

    @MainActor
    private func checkVerificationSession() {
        do {
            guard let session = try VerificationKeychain.load(),
                  matchesSession(session),
                  !session.isExpired else {
                showSessionUnavailable()
                return
            }

            isVerificationSessionReady = true

        } catch {
            showSessionUnavailable()
        }
    }

    // MARK: - Verify Email

    @MainActor
    private func verifyEmail() async {
        guard canVerify else {
            return
        }

        toastCenter.dismiss(for: toastOwner)

        isVerifying = true
        defer {
            isVerifying = false
        }

        isCodeFocused = false

        do {
            guard let session = try VerificationKeychain.load(),
                  matchesSession(session) else {
                showSessionUnavailable()
                return
            }

            try await APIClient.shared.confirmEmail(
                verificationToken: session.verificationToken,
                code: verificationCode
            )

            isEmailVerified = true
            isVerificationSessionReady = false
            verificationCode = ""

            do {
                try VerificationKeychain.delete()

                toastCenter.show(
                    String(
                        localized: "Email verified. Sign in to continue."
                    ),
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
                    String(
                        localized: "The code is invalid or already expired. Please check the code and try again."
                    ),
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
                        message: String(
                            localized: "Your verification session is no longer valid. Please start a new verification session."
                        )
                    )

                } catch {
                    presentVerificationAlert(
                        title: String(
                            localized: "Verification unavailable"
                        ),
                        message: String(
                            localized: "Your verification session is no longer valid. Please try starting new session later."
                        )
                    )
                }

            case .rateLimited(let retryAfterSeconds):
                if let seconds = retryAfterSeconds,
                   seconds > 0 {

                    let minutes = (seconds + 59) / 60

                    showToast(
                        String(
                            localized: "Too many attempts. Please try again in approximately \(minutes) min."
                        ),
                        style: .warning,
                        duration: nil
                    )

                } else {
                    showToast(
                        String(
                            localized: "Too many attempts. Please wait before trying again."
                        ),
                        style: .warning,
                        duration: nil
                    )
                }
            }

        } catch let error as APIError {
            switch error {

            case .httpError(400):
                showToast(
                    String(
                        localized: "The verification request could not be accepted."
                    ),
                    style: .error,
                    duration: nil
                )

            default:
                showToast(
                    String(
                        localized: "Unable to complete verification. Please try again."
                    ),
                    style: .error,
                    duration: nil
                )
            }

        } catch {
            showToast(
                String(
                    localized: "Unable to complete verification. Please try again."
                ),
                style: .error,
                duration: nil
            )
        }
    }

    // MARK: - Resend Code

    @MainActor
    private func resendCode() async {
        guard canResend else {
            return
        }

        toastCenter.dismiss(for: toastOwner)

        isResendingCode = true
        defer {
            isResendingCode = false
        }

        isCodeFocused = false

        do {
            guard let session = try VerificationKeychain.load(),
                  matchesSession(session) else {
                showSessionUnavailable()
                return
            }

            try await APIClient.shared.resendConfirmation(
                verificationToken: session.verificationToken
            )

            showToast(
                String(
                    localized: "If your account requires confirmation, check your inbox for a verification code."
                ),
                style: .info,
                duration: nil
            )

        } catch let error as APIError {
            switch error {

            case .httpError(429):
                showToast(
                    String(
                        localized: "Too many requests. Please wait before requesting another code."
                    ),
                    style: .warning,
                    duration: nil
                )

            default:
                showToast(
                    String(
                        localized: "Unable to process your request right now. Please try again later."
                    ),
                    style: .error,
                    duration: nil
                )
            }

        } catch {
            showToast(
                String(
                    localized: "Unable to process your request right now. Please try again later."
                ),
                style: .error,
                duration: nil
            )
        }
    }

    // MARK: - Alerts

    @MainActor
    private func presentVerificationAlert(
        title: String,
        message: String
    ) {
        verificationAlertTitle = title
        verificationAlertMessage = message
        showVerificationAlert = true
    }

    @MainActor
    private func showSessionUnavailable() {
        isVerificationSessionReady = false

        presentVerificationAlert(
            title: String(
                localized: "Verification unavailable"
            ),
            message: String(
                localized: "We could not access your verification session. Please return and try again."
            )
        )
    }

    // MARK: - Toast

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

// MARK: - Preview

#Preview {
    NavigationStack {
        EMailVerificationView(
            email: "example@mail.com"
        )
    }
    .environmentObject(AuthNavigationCoordinator())
    .environmentObject(ToastCenter())
}
