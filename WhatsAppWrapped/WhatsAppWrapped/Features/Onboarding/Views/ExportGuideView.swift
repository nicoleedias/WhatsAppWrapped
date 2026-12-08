//
//  ExportGuideView.swift
//  WhatsAppWrapped
//
//  Tela 02: os 4 passos para exportar a conversa no WhatsApp e compartilhar direto com o app,
//  ou a opção de salvar em Arquivos e escolher na tela 03.
//

import SwiftUI

struct ExportGuideView: View {
    let openWhatsApp: () -> Void
    let showFilePicker: () -> Void
    let goBack: () -> Void
    /// Só no simulador (DEBUG): importa uma conversa gerada. `true` é o grupo.
    var useSampleChat: ((Bool) -> Void)?

    var body: some View {
        ScreenContainer(backdrop: .cream) {
            BurstDecoration.exportGuide
        } content: {
            TitleBlock(label: "Como exportar", title: "Como exportar sua conversa", back: goBack)
            ExportStepList(steps: ExportStep.all)
            Spacer(minLength: 0)
            VStack(spacing: 16) {
                Button("Abrir o WhatsApp", action: openWhatsApp)
                    .buttonStyle(.rebobina(.primary))
                Button("Prefiro salvar em arquivos", action: showFilePicker)
                    .buttonStyle(.rebobina(.secondary))
            }
        } footer: {
            // Fora do layout (embaixo dos botões), para a tela de teste ter as mesmas posições da real.
            if let useSampleChat {
                HStack(spacing: 24) {
                    Button("🧪 Teste: dupla") { useSampleChat(false) }
                    Button("🧪 Teste: grupo") { useSampleChat(true) }
                }
                .textStyle(.caption)
                .buttonStyle(.plain)
                .foregroundStyle(.ink)
                .padding(.bottom, 14)
            }
        }
    }
}

#Preview {
    ExportGuideView(openWhatsApp: {}, showFilePicker: {}, goBack: {})
}
