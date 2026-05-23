import SwiftUI

struct AuthSplashView: View {
    @State private var scale: CGFloat = 0.78
    @State private var opacity: CGFloat = 0.0

    var body: some View {
        ZStack {
            DS.ColorToken.splashLogoHarmonyBlue
                .ignoresSafeArea()

            VStack(spacing: 16) {
                Image("nobal-edu-logo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 92, height: 92)
                    .scaleEffect(scale)
                    .opacity(opacity)

                Spacer().frame(height: 0)
            }
        }
        .onAppear {
            opacity = 1
            withAnimation(.easeOut(duration: 0.55)) {
                scale = 1.02
            }
            withAnimation(.easeInOut(duration: 0.55).delay(0.55)) {
                scale = 1.0
            }
        }
    }
}

#Preview {
    AuthSplashView()
}
