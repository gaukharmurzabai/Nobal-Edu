import SwiftUI

/// Full registration: credentials → protect access → passcode → profile (4 steps).
struct RegistrationFlowView: View {
    @EnvironmentObject private var auth: AuthStore
    @Environment(\.dismiss) private var dismiss

    @State private var step: Step
    @State private var passcode: String = ""
    @State private var wantsFaceID = false

    private let totalSteps = 4

    enum Step: Int, CaseIterable {
        case credentials = 1
        case protectAccess = 2
        case passcode = 3
        case aboutYou = 4
    }

    init(initialStep: Step = .credentials) {
        _step = State(initialValue: initialStep)
    }

    var body: some View {
        Group {
            switch step {
            case .credentials:
                RegisterCredentialsStepView(
                    step: 1,
                    totalSteps: totalSteps,
                    onBack: { dismiss() },
                    onSuccess: { step = .protectAccess }
                )
            case .protectAccess:
                ProtectAccessOnboardingView(
                    step: 2,
                    totalSteps: totalSteps,
                    onBack: { step = .credentials },
                    onFaceIDAndPasscode: {
                        wantsFaceID = true
                        auth.setAccessProtection(enabled: true)
                        step = .passcode
                    },
                    onPasscodeOnly: {
                        wantsFaceID = false
                        auth.setAccessProtection(enabled: true)
                        step = .passcode
                    }
                )
            case .passcode:
                CreatePasscodeOnboardingView(
                    step: 3,
                    totalSteps: totalSteps,
                    passcode: $passcode,
                    onBack: { step = .protectAccess },
                    onDone: {
                        do {
                            try auth.setPasscode(passcode)
                            step = .aboutYou
                        } catch let error as PasscodeSecurityError {
                            auth.setClientError(error.localizedDescription)
                            passcode = ""
                        } catch {
                            auth.setClientError("Не удалось сохранить код‑пароль.")
                            passcode = ""
                        }
                    }
                )
            case .aboutYou:
                AboutYouOnboardingView(
                    step: 4,
                    totalSteps: totalSteps,
                    onBack: { step = .passcode },
                    onFinish: { auth.finishOnboarding() }
                )
            }
        }
        .background(DS.ColorToken.surface)
    }

    /// Only for in-progress sign-up (no server session yet).
    static func resumeStep(for auth: AuthStore) -> Step {
        guard auth.tokens == nil else { return .credentials }
        if auth.hasPendingRegistration {
            return auth.hasPasscode ? .aboutYou : .protectAccess
        }
        return .credentials
    }
}

#Preview {
    NavigationStack {
        RegistrationFlowView()
            .environmentObject(AuthStore())
    }
}
