//
//  WatchGotchiApp.swift
//  WatchGotchi Watch App
//
//  Created by a.nikonov on 23/07/2023.
//

import SwiftUI

@main
struct WatchGotchi_Watch_AppApp: App {

    init() {
        #if DEBUG && targetEnvironment(simulator)
        // Запуск тестов логики только на симуляторе
        PetLogicTests.runAll()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
