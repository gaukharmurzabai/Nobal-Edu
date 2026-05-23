import SwiftUI

/// Поддержка в профиле — тот же чат с кондуктором, что и на главной.
struct ProfileSupportChatView: View {
    @EnvironmentObject private var consultantStore: ConsultantStore

    var body: some View {
        ConsultantChatView(consultant: consultantStore.consultant)
    }
}
