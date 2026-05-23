//
//  ContentView.swift
//  Nobal Education
//
//  Created by Murzabay Gaukhar on 06.05.2026.
//

import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        VStack(spacing: 0) {
            APIConfigBanner()
            AuthRootView()
        }
        .appTheme()
        .task {
            LocalContentStore.seedIfNeeded(context: modelContext)
        }
    }
}

#Preview {
    ContentView()
}
