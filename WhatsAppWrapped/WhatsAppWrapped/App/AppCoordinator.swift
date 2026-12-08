//
//  AppCoordinator.swift
//  WhatsAppWrapped
//
//  Navegação entre as partes do app: minhas retrospectivas (00), onboarding (01–02), importação (03–07),
//  slides e resumo. O que acontece dentro de cada parte fica no view model dela.
//
//  Primeira vez: onboarding → como exportar → envio/loading → slides → resumo.
//  Depois: minhas retrospectivas → "+ Nova retrospectiva" → (compra, se a grátis já foi usada) → como exportar → …
//  A permissão da IA é pedida sobre o passo a passo, antes de a pessoa sair para o WhatsApp.
//  Pelo compartilhar do WhatsApp: direto para o loading. A retrospectiva é salva ao abrir os slides,
//  então quem chega assim na primeira vez volta para a lista, sem passar pelo onboarding.
//

import Foundation
import Observation

@Observable
final class AppCoordinator {
    enum Step: Equatable {
        case retrospectives // 00
        case onboarding     // 01
        case exportGuide    // 02
        case importing      // 03–07
        case wrapped        // slides
        case summary        // 21
    }

    /// Abre o WhatsApp no botão da tela 02.
    static let whatsAppURL = URL(string: "whatsapp://")!

    private(set) var step: Step
    let importer: ImportViewModel
    let retrospectives: RetrospectivesViewModel
    /// Permissão para usar o Gemini nas frases: pedida na importação, trocada no cartão de "Minhas retrospectivas".
    let aiConsent: AIConsent
    /// Retrospectiva aberta nos slides ou no resumo: a que acabou de ser feita ou uma da lista.
    private(set) var current: WrappedResult?
    /// Slides em andamento. Recriado a cada vez que os slides começam do primeiro.
    private(set) var wrapped: WrappedViewModel?
    /// Revendo uma retrospectiva da lista (os slides ganham o X); falso logo depois de gerar.
    private var isRevisiting = false
    /// Sheet da IA sobre o passo a passo de exportar. Pedido ali, e não depois do arquivo chegar, para a
    /// pessoa não voltar do WhatsApp e dar de cara com uma pergunta.
    var isAskingAIConsent = false

    init(
        phraseGenerator: any SlidePhraseGenerator,
        store: any RetrospectiveStore,
        purchases: any RetrospectivePurchases,
        freeTrial: any FreeTrial,
        aiConsent: AIConsent
    ) {
        self.aiConsent = aiConsent
        importer = ImportViewModel(
            phraseGenerator: phraseGenerator,
            purchases: purchases,
            freeTrial: freeTrial,
            aiConsent: aiConsent
        )
        retrospectives = RetrospectivesViewModel(store: store)
        step = retrospectives.isEmpty && !Self.skipsOnboarding ? .onboarding : .retrospectives
        // Comprou na tela que aparece antes de exportar: segue para o passo a passo.
        importer.onCreditWithoutChat = { [weak self] in self?.showExportGuide() }
    }

    /// No simulador (DEBUG), o app abre direto em "Minhas retrospectivas", sem o onboarding.
    private static var skipsOnboarding: Bool {
        #if DEBUG && targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    #if DEBUG
    /// `-replayFirst` / `-summaryFirst` nos argumentos do scheme: abre a primeira retrospectiva salva
    /// nos slides ou no resumo; `-exportGuide` e `-chooseFile` abrem o passo a passo e a tela de enviar o arquivo. Para conferir telas no simulador sem tocar.
    func openFirstForTesting(arguments: [String]) {
        if arguments.contains("-exportGuide") { start() }
        if arguments.contains("-chooseFile") { showFilePicker() }
        if arguments.contains("-importSample") { importSampleChat(isGroup: false) }
        guard let first = retrospectives.retrospectives.first else { return }
        if arguments.contains("-replayFirst") { replay(first) }
        if let i = arguments.firstIndex(of: "-slide"), i + 1 < arguments.count, let n = Int(arguments[i + 1]) {
            replay(first)
            for _ in 0..<n { wrapped?.advance() }
        }
        if arguments.contains("-summaryFirst") { openSummary(first) }
    }

    /// "Conversa de teste" no simulador: importa uma conversa gerada, como se viesse do WhatsApp.
    func importSampleChat(isGroup: Bool) {
        importFile(SampleChat.makeFile(isGroup: isGroup))
    }
    #endif

    /// "Começar" no onboarding.
    func start() {
        newRetrospective()
    }

    /// "Prefiro salvar em arquivos" (02) e "Já exportei minha conversa" (01): tela de enviar o arquivo.
    func showFilePicker() {
        step = .importing
    }

    /// "+ Nova retrospectiva" e "Rebobinar": volta para o passo a passo de exportar. Sem a grátis e sem
    /// compra guardada, a tela de compra vem antes, para a pessoa não exportar a conversa à toa.
    func newRetrospective() {
        importer.reset()
        if importer.needsPurchaseFirst {
            step = .importing
            importer.showPaywallBeforeExport()
        } else {
            showExportGuide()
        }
    }

    /// Passo a passo de exportar, com o pedido da IA por cima se a pessoa ainda não respondeu.
    private func showExportGuide() {
        importer.reset()
        step = .exportGuide
        isAskingAIConsent = importer.needsConsent
    }

    /// Botões do sheet da IA sobre o passo a passo. Fechar sem responder não decide nada: o pedido
    /// volta quando o arquivo chegar.
    func decideAI(_ decision: AIConsent.Decision) {
        aiConsent.decide(decision)
        isAskingAIConsent = false
    }

    func goBack() {
        switch step {
        case .exportGuide where isAskingAIConsent: isAskingAIConsent = false
        case .exportGuide: step = retrospectives.isEmpty && !Self.skipsOnboarding ? .onboarding : .retrospectives
        case .importing where importer.phase == .chooseFile: step = .exportGuide
        // Com o sheet da IA aberto, o gesto de voltar só fecha o pedido (nada é enviado).
        case .importing where importer.phase == .consent: importer.cancelConsent()
        case .importing where importer.phase == .paywall:
            importer.reset()
            showRetrospectives()
        case .wrapped, .summary: showRetrospectives()
        case .retrospectives, .onboarding, .importing: break
        }
    }

    /// Arquivo compartilhado do WhatsApp (`onOpenURL`). Pode chegar em qualquer tela.
    func importFile(_ url: URL) {
        step = .importing
        importer.importFile(url)
    }

    /// "Ver minha retrospectiva" (07): guarda os números na lista e abre os slides.
    /// Esta primeira vez usa o resultado completo; a versão salva não tem o trecho do textão.
    func showWrapped() {
        guard let result = importer.result else { return }
        retrospectives.save(result)
        isRevisiting = false
        play(result)
    }

    /// "Minhas retrospectivas" no resumo e o gesto de voltar dos slides. Sempre abre a lista (00a), ou o
    /// estado vazio (00b) se nada foi salvo; o onboarding só aparece ao abrir o app pela primeira vez.
    func showRetrospectives() {
        retrospectives.load()
        step = .retrospectives
    }

    /// Toque no cartão.
    func openSummary(_ retrospective: SavedRetrospective) {
        current = retrospective.result
        isRevisiting = true
        step = .summary
    }

    /// "Rever histórias" no menu.
    func replay(_ retrospective: SavedRetrospective) {
        isRevisiting = true
        play(retrospective.result)
    }

    /// "Ver o ano inteiro" no resumo da retrospectiva grátis. Logo depois de fazê-la, a conversa ainda está
    /// na memória e vai direto para a compra; aberta pela lista, é preciso exportar de novo.
    func unlockFullYear() {
        if importer.startFullYear() {
            step = .importing
        } else {
            newRetrospective()
        }
    }

    /// Toque no terço esquerdo do resumo: volta para o último slide, como nas histórias. Dali dá para
    /// voltar até o primeiro.
    func backFromSummary() {
        guard let current else { return }
        play(current, startAtEnd: true)
    }

    /// Fim dos slides.
    func showSummary() {
        guard current != nil else { return }
        step = .summary
    }

    private func play(_ result: WrappedResult, startAtEnd: Bool = false) {
        current = result
        let close: (() -> Void)? = isRevisiting ? { [weak self] in self?.showRetrospectives() } : nil
        wrapped = WrappedViewModel(result: result, startAtEnd: startAtEnd, close: close) { [weak self] in self?.showSummary() }
        step = .wrapped
    }
}
