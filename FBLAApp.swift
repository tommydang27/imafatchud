//
//  FBLAApp.swift
//  FBLA
//
//  Created by Tommy Dang on 2/2/26.
//
//
//  FBLAApp.swift
//  FBLA
//

import SwiftUI
import UIKit

@main
struct FBLAApp: App {

    init() {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(FBLATheme.navy)
        appearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        appearance.titleTextAttributes = [.foregroundColor: UIColor.white]

        UINavigationBar.appearance().standardAppearance = appearance
        UINavigationBar.appearance().scrollEdgeAppearance = appearance
        UINavigationBar.appearance().compactAppearance = appearance

        // Optional: make the back button / toolbar icons match your accent
        UINavigationBar.appearance().tintColor = UIColor(FBLATheme.yellow)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}


