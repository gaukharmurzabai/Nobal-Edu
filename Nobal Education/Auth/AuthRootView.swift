import SwiftUI

struct AuthRootView: View {
    @StateObject private var auth = AuthStore()

    var body: some View {
        Group {
            switch auth.state {
            case .loading:
                AuthSplashView()
            case .unauthenticated:
                NavigationStack {
                    WelcomeView()
                        .environmentObject(auth)
                }
            case .onboarding:
                NavigationStack {
                    RegistrationFlowView(initialStep: RegistrationFlowView.resumeStep(for: auth))
                        .environmentObject(auth)
                }
            case .needsAccessProtection:
                NavigationStack {
                    ProtectAccessView()
                        .environmentObject(auth)
                }
            case .postUnlockSplash:
                AuthSplashView()
                    .task {
                        try? await Task.sleep(for: .milliseconds(1_100))
                        auth.completePostUnlockSplash()
                    }
            case .authenticated:
                MainAppView()
                    .environmentObject(auth)
            }
        }
        .task {
            await APISession.shared.setHandlers(
                refresh: { @MainActor @Sendable in
                    let ok = await auth.refreshIfPossible()
                    return ok ? auth.tokens?.accessToken : nil
                },
                onUnauthorized: { @MainActor @Sendable in
                    await auth.logout()
                }
            )
        }
        .alert("Ошибка", isPresented: Binding(
            get: { auth.lastErrorMessage != nil },
            set: { if !$0 { auth.setClientError(nil) } }
        )) {
            Button("ОК", role: .cancel) {}
        } message: {
            Text(auth.lastErrorMessage ?? "")
        }
    }
}

#Preview("AuthRoot") {
    AuthRootView()
}
