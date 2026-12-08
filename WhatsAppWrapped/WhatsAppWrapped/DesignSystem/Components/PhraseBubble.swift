//
//  PhraseBubble.swift
//  WhatsAppWrapped
//
//  Balão da frase gerada pela IA: emoji + frase curta (normalmente 2 linhas, nunca cortada). Claro em fundos claros,
//  translúcido em fundos escuros e um tom mais escuro no fundo creme (`Backdrop.phraseBubble`).
//  Entra 0,9 s depois do número, com pop.
//

import SwiftUI

struct PhraseBubble: View {
    let emoji: String
    let text: String
    @Environment(\.backdrop) private var backdrop

    var body: some View {
        HStack(spacing: 12) {
            Text(emoji)
                .textStyle(.title)
                .accessibilityHidden(true)
            Text(text)
                .textStyle(.bodyS)
                // A frase nunca é cortada: quando falta espaço, quem cede são os Spacers do slide.
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(backdrop.foreground)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 48)
        .background(backdrop.phraseBubble, in: BubbleShape(radius: 20, tail: .bottomLeading))
        .popEntrance()
    }
}

#Preview {
    VStack {
        PhraseBubble(emoji: "📖", text: "Já dá pra escrever um livro só com essa conversa.")
            .padding().background(.coral).environment(\.backdrop, .coral)
        PhraseBubble(emoji: "🦉", text: "Já dá pra escrever um livro só com essa conversa.")
            .padding().background(.plum).environment(\.backdrop, .plum)
    }
}
