//
//  ChooseFileView.swift
//  WhatsAppWrapped
//
//  Telas 03 e 03b: escolher o .zip ou .txt no app Arquivos. Quando algo dá errado, a tela volta primeiro
//  e o alerta aparece depois, suave, no meio da tela. Só quando o problema é o arquivo o card fica vermelho
//  e balança; se foi a internet ou a IA, o arquivo estava certo e o card fica normal.
//

import SwiftUI
import UniformTypeIdentifiers

struct ChooseFileView: View {
    let viewModel: ImportViewModel
    let goBack: () -> Void
    @State private var isPickingFile = false
    @State private var failureCount = 0
    /// O alerta espera a troca de tela terminar para aparecer.
    @State private var showsAlert = false

    private var isFileProblem: Bool {
        showsAlert && viewModel.failure?.canRetry == false
    }

    var body: some View {
        ScreenContainer(backdrop: .lilac) {
            WavesDecoration.chooseFile
        } content: {
            TitleBlock(label: "Outra forma", title: "Escolha “Salvar em arquivos”", back: goBack)
            FileDropzone(
                fileName: viewModel.selectedFile?.lastPathComponent,
                hasError: isFileProblem
            ) {
                isPickingFile = true
            }
            .shake(trigger: failureCount)
            .sensoryFeedback(.error, trigger: failureCount)
            .entrance(delay: 0.2)
            Spacer(minLength: 0)
            Button("Analisar conversa", action: viewModel.analyzeSelectedFile)
                .buttonStyle(.rebobina(.primary))
                .disabled(viewModel.selectedFile == nil)
        }
        .centeredAlert(isPresented: showsAlert && viewModel.failure != nil) {
            AlertBanner(
                kind: .error,
                title: viewModel.failure?.title ?? "",
                message: viewModel.failure?.message ?? "",
                actionTitle: "Tentar de novo",
                action: viewModel.dismissFailure
            )
        }
        .task(id: viewModel.failure) {
            guard let failure = viewModel.failure else {
                showsAlert = false
                return
            }
            try? await Task.sleep(for: .seconds(Motion.base))
            guard !Task.isCancelled else { return }
            showsAlert = true
            if !failure.canRetry { failureCount += 1 }
        }
        .fileImporter(isPresented: $isPickingFile, allowedContentTypes: [.zip, .plainText]) { result in
            if case .success(let url) = result { viewModel.selectFile(url) }
        }
    }
}

#Preview {
    ChooseFileView(viewModel: ImportViewModel(phraseGenerator: PreviewPhraseGenerator(), purchases: PreviewPurchases(), freeTrial: PreviewFreeTrial(), aiConsent: AIConsent(defaults: nil)), goBack: {})
}
