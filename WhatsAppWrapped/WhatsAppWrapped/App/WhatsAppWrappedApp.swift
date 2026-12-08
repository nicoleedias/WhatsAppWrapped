//
//  WhatsAppWrappedApp.swift
//  WhatsAppWrapped
//
//  Created by Nicole Dias on 07/10/26.
//
//  Ponto de entrada: configura o Firebase e o App Check e monta o app com o gerador de frases do Gemini,
//  as compras do StoreKit e a retrospectiva grátis guardada no Keychain.
//

import FirebaseCore
import FirebaseAppCheck
import SwiftUI

@main
struct WhatsAppWrappedApp: App {
    @State private var coordinator: AppCoordinator

    init() {
        AppCheck.setAppCheckProviderFactory(WrappedAppCheckProviderFactory())
        FirebaseApp.configure()

        let freeTrial = KeychainFreeTrial()
        let aiConsent = AIConsent()
        #if DEBUG
        if CommandLine.arguments.contains("-resetFreeTrial") { freeTrial.reset() }
        if CommandLine.arguments.contains("-resetAIConsent") { aiConsent.reset() }
        #endif
        // Criado na abertura para já ouvir as compras que terminaram fora do app (Ask to Buy, app fechado no meio).
        let purchases = StoreKitPurchases()
        _coordinator = State(initialValue: AppCoordinator(
            phraseGenerator: GeminiPhraseGenerator(),
            store: FileRetrospectiveStore(),
            purchases: purchases,
            freeTrial: freeTrial,
            aiConsent: aiConsent
        ))
        Task { await purchases.prepare() }
        // Pega o token do App Check logo na abertura (no App Attest, a primeira vez envolve os servidores
        // da Apple). Sem isso, ele era buscado junto com o primeiro pedido ao Gemini, que estourava o tempo.
        // Não manda nada da conversa: só prova ao Firebase que o app é o de verdade.
        Task { _ = try? await AppCheck.appCheck().token(forcingRefresh: false) }
        #if DEBUG
        coordinator.openFirstForTesting(arguments: CommandLine.arguments)
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView(coordinator: coordinator)
        }
    }
}
