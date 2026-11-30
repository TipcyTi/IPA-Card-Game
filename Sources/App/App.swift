import Foundation
import SwiftUI

@main
struct YouyouCardsApp: App {
    init() {
        if AppLaunch.selfTest {
            SelfTest.run()
            exit(0)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
