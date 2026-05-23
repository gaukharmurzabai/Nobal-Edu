import SwiftUI

/// Legacy entry — registration is `RegistrationFlowView` (4 steps).
struct RegisterView: View {
  var body: some View {
    RegistrationFlowView()
  }
}

#Preview {
  NavigationStack {
    RegisterView()
      .environmentObject(AuthStore())
  }
}
