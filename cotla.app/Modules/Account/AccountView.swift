//
//  AccountView.swift
//  cotla.app
//

import PhotosUI
import Supabase
import SwiftUI

/// Perfil da conta logada: foto, tema, avisos, sair e excluir.
/// A App Store exige que quem cria conta no app consiga excluí-la por ele.
struct AccountView: View {
    let email: String?
    let onClose: () -> Void

    @State private var avatar: UIImage?
    @State private var photoItem: PhotosPickerItem?
    @State private var isUploadingPhoto = false
    @State private var theme            = ProfileSettings.theme.rawValue
    @State private var notifications    = ProfileSettings.notificationsEnabled
    @State private var notificationsDenied = false

    @State private var confirmDelete          = false
    @State private var confirmUnsyncedSignOut = false
    @State private var isWorking              = false
    @State private var showPlans              = false
    @State private var errorMessage: String?

    private let brand = Color("BrandGreen")

    var body: some View {
        NavigationStack {
            Form {
                header

                Section {
                    LabeledContent {
                        Text(Plan.name).foregroundStyle(brand).bold()
                    } label: {
                        row("Seu plano", icon: "crown.fill", color: brand)
                    }

                    Button { showPlans = true } label: {
                        row("Ver planos", icon: "list.bullet.rectangle.fill", color: .orange)
                    }
                    .foregroundStyle(.primary)
                } header: {
                    Text("Plano")
                } footer: {
                    if !Plan.isPro {
                        Text("No Grátis: até \(Plan.freeWalletLimit) carteiras e \(PriceTargetStore.limit) miras de preço.")
                    }
                }

                Section("Preferências") {
                    LabeledContent {
                        Picker("Tema", selection: $theme) {
                            Image(systemName: "circle.lefthalf.filled").tag(0).accessibilityLabel("Sistema")
                            Image(systemName: "sun.max.fill").tag(1).accessibilityLabel("Claro")
                            Image(systemName: "moon.fill").tag(2).accessibilityLabel("Escuro")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 150)
                    } label: {
                        row("Tema", icon: "paintbrush.fill", color: .indigo)
                    }

                    Toggle(isOn: $notifications) {
                        row("Notificações", icon: "bell.badge.fill", color: .red)
                    }
                    .tint(brand)
                }

                Section {
                    Button {
                        Task { await startSignOut() }
                    } label: {
                        row("Sair", icon: "rectangle.portrait.and.arrow.right", color: .gray)
                    }
                    .foregroundStyle(.primary)
                } footer: {
                    Text("Ao sair, a carteira é apagada deste aparelho. Ela volta quando você entrar de novo.")
                }

                Section {
                    Button(role: .destructive) { confirmDelete = true } label: {
                        row("Excluir conta", icon: "trash.fill", color: .red)
                    }
                } footer: {
                    Text("Apaga sua conta, sua foto e a carteira guardada na nuvem. A carteira salva neste aparelho continua aqui.")
                }

                if let errorMessage {
                    Section {
                        Text(errorMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Perfil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK", action: onClose)
                }
            }
            .task {
                await ProfileSettings.pull()
                theme         = ProfileSettings.theme.rawValue
                notifications = ProfileSettings.notificationsEnabled
                avatar        = await ProfileSettings.loadAvatar()
            }
            .onChange(of: theme) { _, value in
                ProfileSettings.setTheme(UIUserInterfaceStyle(rawValue: value) ?? .unspecified)
            }
            .onChange(of: notifications) { _, enabled in
                guard enabled != ProfileSettings.notificationsEnabled else { return }
                Task {
                    if await !ProfileSettings.setNotifications(enabled) {
                        notifications       = false
                        notificationsDenied = true
                    }
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task { await uploadPhoto(item) }
            }
            .alert("Notificações desativadas", isPresented: $notificationsDenied) {
                Button("Abrir Ajustes") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                }
                Button("Agora não", role: .cancel) {}
            } message: {
                Text("Para receber avisos de vencimentos, proventos e mira de preço, permita as notificações do Cotla nos Ajustes do iPhone.")
            }
            .confirmationDialog("Sair sem salvar na nuvem?", isPresented: $confirmUnsyncedSignOut, titleVisibility: .visible) {
                Button("Sair mesmo assim", role: .destructive) {
                    Task { await signOut() }
                }
            } message: {
                Text("Não foi possível enviar a carteira para a nuvem agora. Ao sair, ela é apagada deste aparelho e as alterações que ainda não subiram se perdem.")
            }
            .confirmationDialog("Excluir sua conta?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Excluir conta", role: .destructive) {
                    Task {
                        // `delete_user` é uma função no banco (supabase/migrations) que apaga só o usuário logado.
                        await run {
                            await ProfileSettings.deleteAvatar()
                            try await SupabaseService.client.rpc("delete_user").execute()
                            PortfolioSync.forgetAccount()
                            try await SupabaseService.client.auth.signOut()
                        }
                    }
                }
            } message: {
                Text("Isso não pode ser desfeito.")
            }
            .disabled(isWorking)
            .sheet(isPresented: $showPlans) { PlansView(reason: nil) }
        }
    }

    // MARK: - Cabeçalho

    private var header: some View {
        Section {
            VStack(spacing: 12) {
                PhotosPicker(selection: $photoItem, matching: .images) {
                    ZStack(alignment: .bottomTrailing) {
                        Group {
                            if let avatar {
                                Image(uiImage: avatar).resizable().scaledToFill()
                            } else {
                                Text(initials)
                                    .font(.system(size: 38, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                                    .background(brand.gradient)
                            }
                        }
                        .frame(width: 104, height: 104)
                        .clipShape(Circle())
                        .overlay {
                            if isUploadingPhoto {
                                Circle().fill(.black.opacity(0.4))
                                ProgressView().tint(.white)
                            }
                        }

                        Image(systemName: "camera.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(brand, in: Circle())
                            .overlay(Circle().stroke(Color(.systemGroupedBackground), lineWidth: 3))
                    }
                }
                .buttonStyle(.plain)
                .disabled(isUploadingPhoto)
                .accessibilityLabel("Alterar foto de perfil")

                VStack(spacing: 4) {
                    Text(email ?? "—")
                        .font(.headline)
                    Text("Carteira sincronizada na nuvem")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
        }
        .listRowBackground(Color.clear)
    }

    private var initials: String {
        String(email?.first.map { String($0) } ?? "?").uppercased()
    }

    private func row(_ title: String, icon: String, color: Color) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(color.gradient, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
    }

    // MARK: - Ações

    private func uploadPhoto(_ item: PhotosPickerItem) async {
        isUploadingPhoto = true
        errorMessage     = nil
        defer {
            isUploadingPhoto = false
            photoItem        = nil
        }

        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
            errorMessage = "Não deu para abrir essa foto."
            return
        }

        do {
            avatar = try await ProfileSettings.uploadAvatar(image)
        } catch {
            errorMessage = "Não deu para salvar a foto. Confira a conexão e tente de novo."
        }
    }

    private func startSignOut() async {
        isWorking = true
        let synced = await PortfolioSync.syncBeforeSignOut()
        isWorking = false

        if synced {
            await signOut()
        } else {
            confirmUnsyncedSignOut = true
        }
    }

    /// Só limpa o aparelho se o logout deu certo; se falhar, continua logado e com a carteira.
    private func signOut() async {
        await run {
            try await SupabaseService.client.auth.signOut()
            PortfolioSync.clearAfterSignOut()
        }
    }

    private func run(_ operation: () async throws -> Void) async {
        isWorking    = true
        errorMessage = nil
        defer { isWorking = false }

        do {
            try await operation()
            onClose()
        } catch {
            errorMessage = "Não deu certo. Confira a conexão e tente de novo."
        }
    }
}
