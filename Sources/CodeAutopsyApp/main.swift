import AppKit
import SwiftUI
import CodeAutopsyCore

@main
struct CodeAutopsyApp: App {
    @StateObject private var controller = CaseStoreController(
        store: FileCaseStore()
    )

    var body: some Scene {
        WindowGroup("Code Autopsy") {
            ContentView()
                .environmentObject(controller)
                .onAppear {
                    NSApp.setActivationPolicy(.regular)
                    NSApp.activate(ignoringOtherApps: true)
                    Task { await controller.load() }
                }
        }
    }
}
