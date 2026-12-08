//
//  ImportFlowView.swift
//  WhatsAppWrapped
//
//  Mostra a tela da importação em que a pessoa está (escolher arquivo, permissão da IA, carregando, compra ou pronto), com fade entre elas.
//

import SwiftUI

struct ImportFlowView: View {
    let viewModel: ImportViewModel
    let showWrapped: () -> Void
    let goBack: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    /// O sheet só abre depois que a tela apareceu e o app está ativo. Pelo compartilhar do WhatsApp, o pedido
    /// chegava com o app ainda voltando para a frente, o sheet não abria e a tela ficava travada.
    @State private var showsConsent = false

    var body: some View {
        ZStack {
            switch viewModel.phase {
            // A permissão da IA é um sheet sobre a tela de envio; fechar o sheet cancela, sem enviar nada.
            case .chooseFile, .consent:
                ChooseFileView(viewModel: viewModel, goBack: goBack)
                    .sheet(isPresented: isAskingConsent) {
                        AIConsentSheet(
                            primary: .init(title: "Permitir e continuar", perform: viewModel.allowAI),
                            secondary: .init(title: "Continuar sem IA", perform: viewModel.continueWithoutAI)
                        )
                    }
            case .loading:
                LoadingView()
            case .paywall:
                PaywallView(viewModel: viewModel, goBack: goBack)
            case .ready:
                ReadyView(year: viewModel.retrospectiveYear, isTrial: viewModel.isTrialResult, showWrapped: showWrapped)
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: Motion.base), value: viewModel.phase)
        .task(id: viewModel.phase == .consent && scenePhase == .active) {
            guard viewModel.phase == .consent, scenePhase == .active else {
                showsConsent = false
                return
            }
            try? await Task.sleep(for: .seconds(Motion.base + 0.2))
            guard !Task.isCancelled else { return }
            showsConsent = true
        }
    }

    private var isAskingConsent: Binding<Bool> {
        Binding(
            get: { showsConsent && viewModel.phase == .consent },
            set: {
                showsConsent = $0
                if !$0 { viewModel.cancelConsent() }
            }
        )
    }
}
