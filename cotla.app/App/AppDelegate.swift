//
//  AppDelegate.swift
//  cotla.app
//
//  Created by Luiz Felipe on 08/09/26.
//

import UIKit
import SDWebImage
import SDWebImageSVGCoder
import UserNotifications
import BackgroundTasks

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        SDImageCodersManager.shared.addCoder(SDImageSVGCoder.shared)

        UNUserNotificationCenter.current().delegate = self
        PortfolioNotifications.requestAuthorization()

        // Precisa ser síncrono aqui, antes do app terminar de iniciar (exigência do BGTaskScheduler).
        PriceTargetChecker.register()
        PriceTargetChecker.scheduleNext()

        return true
    }

    /// Reagenda ao sair pro background: a checagem só roda nesse estado, nunca com o app aberto.
    func applicationDidEnterBackground(_ application: UIApplication) {
        PriceTargetChecker.scheduleNext()
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }

}

extension AppDelegate: UNUserNotificationCenterDelegate {
    /// Sem isso, o aviso não aparece quando o app já está aberto.
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

