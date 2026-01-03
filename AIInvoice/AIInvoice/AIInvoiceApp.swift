//
//  AIInvoiceApp.swift
//  AIInvoice
//
//  Created by Ruinow Z on 2025/12/31.
//

import SwiftUI
import SwiftData

@main
struct AIInvoiceApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Transaction.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    @State private var screenshotProcessor = ScreenshotProcessor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(screenshotProcessor)
                .onOpenURL { url in
                    handleURL(url)
                }
        }
        .modelContainer(sharedModelContainer)
    }

    private func handleURL(_ url: URL) {
        // 处理快捷指令触发：aiinvoice://analyze-screenshot
        guard url.scheme == "aiinvoice",
              url.host == "analyze-screenshot" else {
            return
        }

        // 触发截图处理
        Task {
            await screenshotProcessor.processScreenshot(modelContext: sharedModelContainer.mainContext)
        }
    }
}
