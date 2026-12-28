import SwiftData
import SwiftUI

@main
struct FinTrackApp: App {
    private let storage = Result { try Self.openStorage() }

    var body: some Scene {
        WindowGroup {
            switch storage {
            case .success(let container):
                RootView().modelContainer(container)
            case .failure(let error):
                ContentUnavailableView(
                    "Saved data could not be opened",
                    systemImage: "externaldrive.badge.exclamationmark",
                    description: Text(error.localizedDescription)
                )
            }
        }
    }

    @MainActor
    private static func openStorage() throws -> ModelContainer {
        let container = try ModelContainer(
            for: Transaction.self, Category.self, Budget.self,
            configurations: configuration()
        )
        try FinanceStore(context: container.mainContext).addDefaultCategories()
        return container
    }

    /// UI tests use their own file, so running them never touches the user's records.
    private static func configuration() throws -> ModelConfiguration {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-uiTesting") {
            let folder = URL.applicationSupportDirectory.appending(path: "UITests")
            if arguments.contains("-resetData"), FileManager.default.fileExists(atPath: folder.path) {
                try FileManager.default.removeItem(at: folder)
            }
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            return ModelConfiguration(url: folder.appending(path: "test.store"))
        }
        #endif
        return ModelConfiguration()
    }
}
