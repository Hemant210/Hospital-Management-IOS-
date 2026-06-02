//
//  test2App.swift
//  test2
//
//  Created by ICT2Batch1 on 19/05/26.
//

import SwiftUI

@main
struct test2App: App {
    let persistenceController = PersistenceController.shared
    
    // Tracks session status across view switches and device restarts
    @AppStorage("isUserLoggedIn") private var isUserLoggedIn: Bool = false
    
    // Global alert coordinator manager instance
    @StateObject private var alertManager = AlertManager()
    
    var body: some Scene {
        WindowGroup {
            Group {
                if isUserLoggedIn {
                    // Once logged in, this coordinator takes over completely
                    MainTabCoordinatorView()
                } else {
                    // Pass the binding state into LoginView so it can flip the switch
                    LoginView()
                }
            }
            .environmentObject(alertManager) // 👈 Automatically sends alert manager to ALL child screens
            .useGlobalAlerts(managedBy: alertManager) // 👈 Renders your custom alert box on top of everything
            .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
