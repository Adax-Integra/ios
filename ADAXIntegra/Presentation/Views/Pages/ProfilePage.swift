//
//  ProfilePage.swift
//  ADAXIntegra
//
//  Created by armando fuentes on 22/09/26.
//

import SwiftUI

struct ProfilePage: View {
  @EnvironmentObject private var session: AuthSession
  @StateObject private var viewModel = ProfileViewModel()
  @State private var showLogoutConfirmation = false
  @State private var showDeactivateConfirmation = false
  @State private var showDeactivateError = false
  @State private var isDeactivating = false
  @State private var showDeleteConfirmation = false
  @State private var showDeleteError = false
  @State private var isDeleting = false

  // Same rule as ViewAndEditProfileViewModel: staff roles take precedence
  private var isExternal: Bool {
    session.roles.contains("external") && !session.roles.contains("admin")
      && !session.roles.contains("internal")
  }

  private var canDeactivate: Bool {
    session.roles.contains("internal") && !session.roles.contains("admin")
  }

  var body: some View {
    NavigationStack {
      ZStack {
        Color("Background").ignoresSafeArea()

        if viewModel.isLoading {
          ProgressView()
        } else if let errorMessage = viewModel.errorMessage {
          Text(errorMessage)
            .font(.system(size: 15))
            .foregroundColor(Color("InsideTextAndIcons"))
            .multilineTextAlignment(.center)
            .padding(20)
        } else if viewModel.profile != nil {
          // scrolls so "Cerrar sesión" is reachable on short screens (iPhone SE, iPad windows)
          ScrollView { content }
        }
      }
      .toolbar(.hidden, for: .navigationBar)
      .task { await viewModel.loadProfile(for: session.userId) }
      .confirmDialog(
        isPresented: $showLogoutConfirmation,
        title: "Cerrar sesión",
        message: "¿Quieres cerrar tu sesión?",
        confirmTitle: "Cerrar sesión"
      ) {
        Task { await session.logout() }
      }
      .confirmDialog(
        isPresented: $showDeactivateConfirmation,
        title: "Desactivar cuenta",
        message:
          "Tu cuenta quedará inactiva y no podrás volver a iniciar sesión. Esta acción no se puede deshacer.",
        confirmTitle: "Desactivar"
      ) {
        isDeactivating = true
        Task {
          let success = await session.deactivateAccount()
          if !success {
            isDeactivating = false
            showDeactivateError = true
          }
        }
      }
      .confirmDialog(
        isPresented: $showDeleteConfirmation,
        title: "Eliminar cuenta",
        message:
          "Se eliminarán tu cuenta, tu expediente, tus casos y tus documentos. Esta acción no se puede deshacer.",
        confirmTitle: "Eliminar"
      ) {
        isDeleting = true
        Task {
          if !(await session.deleteAccount()) {
            isDeleting = false
            showDeleteError = true
          }
        }
      }
      .alert("No se pudo eliminar la cuenta", isPresented: $showDeleteError) {
        Button("Entendido", role: .cancel) {}
      } message: {
        Text("Revisa tu conexión e inténtalo de nuevo.")
      }
      .alert("No se pudo desactivar la cuenta", isPresented: $showDeactivateError) {
        Button("Entendido", role: .cancel) {}
      } message: {
        Text("Revisa tu conexión e inténtalo de nuevo.")
      }
    }
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 16) {
      ProfileHeader(
        initials: viewModel.initials,
        fullName: viewModel.fullName,
        memberSince: viewModel.memberSince
      ) {
        if isExternal {
          VerificationBadge(
            status: viewModel.profile?.verification ?? .noVerificado
          )
          .padding(.top, 2)
        }
      }

      Text("Información Personal")
        .font(.system(size: 15, weight: .semibold))
        .foregroundColor(Color("OnBackground"))
        .padding(.top, 8)

      NavigationLink {
        ViewAndEditProfilePage(userId: session.userId, roles: session.roles)
      } label: {
        MenuRow(
          icon: "person",
          title: "Datos Personales",
          subtitle: isExternal ? "Nombre, teléfono, dirección" : "Nombre, teléfono"
        )
      }

      NavigationLink {
        ChangePasswordPage()
      } label: {
        MenuRow(
          icon: "lock",
          title: "Seguridad",
          subtitle: "Cambio de contraseña"
        )
      }

      // R-06: only external users upload identity documents
      if isExternal {
        NavigationLink {
          IdentityDocumentsPage(userId: session.userId)
        } label: {
          MenuRow(
            icon: "person.text.rectangle",
            title: "Mis documentos",
            subtitle: "INE y comprobante de domicilio"
          )
        }
      }

      // App Store 5.1.1(i): the privacy notice must stay reachable after consent
      Link(destination: URL(string: "https://adaxdigitales.com/aviso-de-privacidad/adax-integra")!) {
        MenuRow(
          icon: "hand.raised",
          title: "Aviso de privacidad",
          subtitle: "Cómo usamos y protegemos tus datos"
        )
      }

      if isExternal || canDeactivate {
        Text("Acciones")
          .font(.system(size: 15, weight: .semibold))
          .foregroundColor(Color("OnBackground"))
          .padding(.top, 8)

        if isExternal {
          Button {
            showDeleteConfirmation = true
          } label: {
            DangerMenuRow(
              icon: "person.crop.circle.badge.xmark",
              title: "Eliminar cuenta",
              subtitle: "Borra tu cuenta y todos tus datos"
            )
          }
          .buttonStyle(.plain)
          .disabled(isDeleting)
        }

        if canDeactivate {
          Button {
            showDeactivateConfirmation = true
          } label: {
            DangerMenuRow(
              icon: "trash",
              title: "Desactivar cuenta",
              subtitle: "Esta acción no se puede deshacer"
            )
          }
          .buttonStyle(.plain)
          .disabled(isDeactivating)
        }
      }

      Spacer()

      PrimaryButton(
        title: "Cerrar sesión",
        isDisabled: false,
        action: { showLogoutConfirmation = true }
      )
    }
    .padding(20)
  }
}

#Preview {
  ProfilePage()
    .environmentObject(AuthSession())
}
