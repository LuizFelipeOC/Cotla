//
//  ProfileSettings.swift
//  cotla.app
//

import Supabase
import UIKit
import UserNotifications

/// Preferências do Perfil (tema, avisos e foto). Valem no aparelho na hora e sobem para a conta em `profiles`
/// e no bucket `avatars` (supabase/migrations). Ao abrir o app ou entrar na conta, o que está na conta vence.
/// ponytail: se a gravação falha sem rede e o app volta antes de tentar de novo, a conta sobrescreve a mudança.
/// Guardar `updated_at` local e comparar, como em `PortfolioMerge`, se isso incomodar.
enum ProfileSettings {

    nonisolated struct Row: Codable {
        let userId: UUID
        let theme: Int
        let notifications: Bool

        enum CodingKeys: String, CodingKey {
            case userId = "user_id"
            case theme, notifications
        }
    }

    static let notificationsKey = "notificationsEnabled"

    // MARK: - Aparelho

    static var theme: UIUserInterfaceStyle {
        UIUserInterfaceStyle(rawValue: UserDefaults.standard.integer(forKey: WelcomeViewController.themeKey)) ?? .unspecified
    }

    static var notificationsEnabled: Bool {
        UserDefaults.standard.object(forKey: notificationsKey) as? Bool ?? true
    }

    static func setTheme(_ style: UIUserInterfaceStyle) {
        UserDefaults.standard.set(style.rawValue, forKey: WelcomeViewController.themeKey)
        applyTheme()
        push()
    }

    /// Ligar pede a permissão do iOS; false se ela foi negada (aí só dá para liberar nos Ajustes).
    static func setNotifications(_ enabled: Bool) async -> Bool {
        let center = UNUserNotificationCenter.current()
        if enabled {
            guard (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) == true else { return false }
        } else {
            center.removeAllPendingNotificationRequests()
        }

        UserDefaults.standard.set(enabled, forKey: notificationsKey)
        push()
        return true
    }

    static func applyTheme() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.windows.forEach { $0.overrideUserInterfaceStyle = theme }
        }
    }

    // MARK: - Conta

    static func pull() async {
        guard let user = SupabaseService.client.auth.currentUser,
              let rows: [Row] = try? await SupabaseService.client.from("profiles")
                .select()
                .eq("user_id", value: user.id.uuidString)
                .limit(1)
                .execute()
                .value,
              let row = rows.first else { return }

        UserDefaults.standard.set(row.theme, forKey: WelcomeViewController.themeKey)
        UserDefaults.standard.set(row.notifications, forKey: notificationsKey)
        if !row.notifications { UNUserNotificationCenter.current().removeAllPendingNotificationRequests() }
        applyTheme()
    }

    private static func push() {
        guard let user = SupabaseService.client.auth.currentUser else { return }
        let row = Row(userId: user.id, theme: theme.rawValue, notifications: notificationsEnabled)
        Task { try? await SupabaseService.client.from("profiles").upsert(row).execute() }
    }

    // MARK: - Foto

    private static func avatarPath(_ userId: UUID) -> String { "\(userId.uuidString.lowercased())/avatar.jpg" }

    /// nil sem foto, sem rede ou sem conta.
    static func loadAvatar() async -> UIImage? {
        guard let user = SupabaseService.client.auth.currentUser,
              let data = try? await SupabaseService.client.storage.from("avatars").download(path: avatarPath(user.id))
        else { return nil }
        return UIImage(data: data)
    }

    /// Reduz para 512 px (o bucket aceita até 2 MB) e substitui a foto anterior.
    static func uploadAvatar(_ image: UIImage) async throws -> UIImage {
        guard let user = SupabaseService.client.auth.currentUser else { throw CancellationError() }

        let side    = min(image.size.width, image.size.height)
        let scale   = 512 / side
        let format  = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512), format: format).image { _ in
            // Corta no centro para ficar quadrada.
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            image.draw(in: CGRect(x: (512 - size.width) / 2, y: (512 - size.height) / 2, width: size.width, height: size.height))
        }

        guard let data = resized.jpegData(compressionQuality: 0.8) else { throw CancellationError() }
        try await SupabaseService.client.storage.from("avatars")
            .upload(avatarPath(user.id), data: data, options: FileOptions(cacheControl: "0", contentType: "image/jpeg", upsert: true))
        return resized
    }

    /// Arquivos no Storage não somem com o cascade da conta: apagar antes de excluí-la.
    static func deleteAvatar() async {
        guard let user = SupabaseService.client.auth.currentUser else { return }
        _ = try? await SupabaseService.client.storage.from("avatars").remove(paths: [avatarPath(user.id)])
    }
}
