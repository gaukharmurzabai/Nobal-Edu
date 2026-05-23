import SwiftUI

// MARK: - Welcome (Figma: iPhone 13 & 14 — frame 9)

private enum WelcomeLayout {
    /// Hero — үстіңгі бөліг; төменгі ақ панельде батырмалар әрқашан сыйуы керек.
    static let heroHeightRatio: CGFloat = 0.60
    /// Жоғарғы бұрыштар дөңгелекрек.
    static let cardTopCornerRadius: CGFloat = 40
    /// Ақ панель hero үстіне қабысады — жоғарғы дөңгелек бұрыштар көк фонда көрінеді.
    static let cardOverlap: CGFloat = 44
    /// Асты қосымша бос орын жоқ (тек safe area).
    static let cardBottomPadding: CGFloat = 0

    static let gridStep: CGFloat = 22
    static let gridLineOpacity: CGFloat = 0.09

    static let headlineSize: CGFloat = 22
    static let bodySize: CGFloat = 13
    static let titleToBody: CGFloat = 12
    static let bodyToButtons: CGFloat = 22
    static let buttonSpacing: CGFloat = 12
    static let cardHorizontalPadding: CGFloat = 24
    static let cardTopPadding: CGFloat = 44
    /// Тақырып + мәтін + 2 батырма төменге.
    static let cardContentDrop: CGFloat = 10

    static let heroImageOffsetY: CGFloat = 42
    static let heroImageScale: CGFloat = 1.12
    static let heroImageBottomFade: CGFloat = 88
    static let heroWaveBandHeight: CGFloat = 56
}

struct WelcomeView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var showLogin = false
    @State private var showRegister = false

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let bottomInset = geo.safeAreaInsets.bottom
            let heroHeight = size.height * WelcomeLayout.heroHeightRatio
            let whiteTop = heroHeight - WelcomeLayout.cardOverlap
            let whiteHeight = size.height - whiteTop

            ZStack(alignment: .top) {
                DS.ColorToken.splashLogoHarmonyBlue
                    .ignoresSafeArea()

                heroSection(width: size.width, height: heroHeight)
                    .frame(width: size.width, height: heroHeight, alignment: .top)

                bottomCard(bottomInset: bottomInset)
                    .frame(width: size.width, height: whiteHeight, alignment: .top)
                    .offset(y: whiteTop)
            }
            .frame(width: size.width, height: size.height)
        }
        .ignoresSafeArea()
        .preferredColorScheme(.light)
        .navigationBarHidden(true)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationDestination(isPresented: $showLogin) {
            LoginView()
                .environmentObject(auth)
        }
        .navigationDestination(isPresented: $showRegister) {
            RegistrationFlowView()
                .environmentObject(auth)
        }
    }

    // MARK: Hero

    private func heroSection(width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            welcomeGridOverlay
                .frame(width: width, height: height)
                .clipped()

            BundledResourceImage(name: "Gemini_Generated_Image_agpsm2agpsm2agps", contentMode: .fill)
                .scaleEffect(WelcomeLayout.heroImageScale)
                .offset(y: WelcomeLayout.heroImageOffsetY)
                .frame(width: width, height: height)
                .clipped()

            LinearGradient(
                colors: [
                    Color.clear,
                    DS.ColorToken.splashLogoHarmonyBlue.opacity(0.15),
                    DS.ColorToken.splashLogoHarmonyBlue.opacity(0.72)
                ],
                startPoint: UnitPoint(x: 0.5, y: 0.55),
                endPoint: .bottom
            )
            .frame(height: WelcomeLayout.heroImageBottomFade)
            .frame(maxHeight: .infinity, alignment: .bottom)

            WelcomeHeroBottomWave()
                .fill(DS.ColorToken.splashLogoHarmonyBlue)
                .frame(width: width, height: WelcomeLayout.heroWaveBandHeight)
                .offset(y: WelcomeLayout.heroWaveBandHeight * 0.35)
        }
        .frame(width: width, height: height)
    }

    // MARK: Bottom card

    private var welcomeCardTopClip: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: WelcomeLayout.cardTopCornerRadius,
            bottomLeadingRadius: 0,
            bottomTrailingRadius: 0,
            topTrailingRadius: WelcomeLayout.cardTopCornerRadius,
            style: .continuous
        )
    }

    private func bottomCard(bottomInset: CGFloat) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                Text("Начни свой путь к\nуниверситету")
                    .font(.system(size: WelcomeLayout.headlineSize, weight: .semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(red: 0.08, green: 0.09, blue: 0.12))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Исследуй вузы, подавай заявки и следи за\nпоступлением в одном месте — просто и удобно")
                    .font(.system(size: WelcomeLayout.bodySize, weight: .regular))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(red: 0.08, green: 0.09, blue: 0.12).opacity(0.55))
                    .lineSpacing(3)
                    .padding(.top, WelcomeLayout.titleToBody)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: WelcomeLayout.buttonSpacing) {
                    Button("Войти") { showLogin = true }
                        .buttonStyle(PrimaryButtonStyle())

                    Button("Зарегистрироваться") { showRegister = true }
                        .buttonStyle(WelcomeOutlineButtonStyle())
                }
                .padding(.top, WelcomeLayout.bodyToButtons)
            }
            .padding(.horizontal, WelcomeLayout.cardHorizontalPadding)
            .padding(.top, WelcomeLayout.cardTopPadding + WelcomeLayout.cardContentDrop)
            .padding(.bottom, max(bottomInset, 20))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.white)
        .clipShape(welcomeCardTopClip)
        .shadow(color: Color.black.opacity(0.08), radius: 20, x: 0, y: -6)
    }

    private var welcomeGridOverlay: some View {
        Canvas { context, size in
            let step = WelcomeLayout.gridStep
            let lineColor = Color.white.opacity(WelcomeLayout.gridLineOpacity)
            var x: CGFloat = 0
            while x <= size.width + step {
                var path = Path()
                path.move(to: CGPoint(x: x, y: 0))
                path.addLine(to: CGPoint(x: x, y: size.height))
                context.stroke(path, with: .color(lineColor), lineWidth: 1)
                x += step
            }
            var y: CGFloat = 0
            while y <= size.height + step {
                var path = Path()
                path.move(to: CGPoint(x: 0, y: y))
                path.addLine(to: CGPoint(x: size.width, y: y))
                context.stroke(path, with: .color(lineColor), lineWidth: 1)
                y += step
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Shapes

private struct WelcomeHeroBottomWave: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.08))
        p.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.midY + rect.height * 0.12),
            control1: CGPoint(x: rect.width * 0.28, y: rect.minY - rect.height * 0.05),
            control2: CGPoint(x: rect.width * 0.72, y: rect.maxY - rect.height * 0.08)
        )
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

private struct WelcomeOutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundColor(DS.ColorToken.primaryBlue)
            .background(Color.white)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(DS.ColorToken.primaryBlue, lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.88 : 1)
    }
}

#Preview {
    NavigationStack {
        WelcomeView()
            .environmentObject(AuthStore())
    }
}
