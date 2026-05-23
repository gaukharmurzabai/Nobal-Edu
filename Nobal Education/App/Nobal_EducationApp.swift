//
//  Nobal_EducationApp.swift
//  Nobal Education
//
//  Created by Murzabay Gaukhar on 06.05.2026.
//

import SwiftData
import SwiftUI

@main
struct Nobal_EducationApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: [
            QuickNote.self,
            CalendarTask.self,
            PrepTip.self,
            CachedAdmissionProgress.self,
        ])
    }
}
