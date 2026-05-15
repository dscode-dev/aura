import SwiftUI

@main
struct AuraApp: App {
    @StateObject private var runtime = AuraRuntime()

    var body: some Scene {
        WindowGroup {
            AuraMainView()
                .environmentObject(runtime)
                .task {
                    await runtime.start()
                }
        }
    }
}
