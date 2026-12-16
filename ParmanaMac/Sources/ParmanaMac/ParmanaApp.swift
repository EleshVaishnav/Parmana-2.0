import AppKit
import SwiftUI

@main
struct ParmanaApp: App {
    @State private var client = HarnessClient()

    var body: some Scene {
        WindowGroup("Parmana 2.0") {
            NavigationSplitView {
                SidebarView(client: client)
                    .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 300)
            } detail: {
                ChatView(client: client)
            }
            .frame(minWidth: 880, minHeight: 580)
            .sheet(isPresented: $client.showSetupSheet) {
                SetupSheet(client: client)
            }
            .onAppear {
                NSApp.setActivationPolicy(.regular)
                NSApp.activate(ignoringOtherApps: true)
                client.start()
            }
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Chat") {
                    client.clearSession()
                }
                .keyboardShortcut("n", modifiers: .command)
            }
        }

        Settings {
            SettingsView(client: client)
        }
    }
}
