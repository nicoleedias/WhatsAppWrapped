//
//  SampleChat.swift
//  WhatsAppWrapped
//
//  Só para testar no simulador, sem iPhone nem conversa de verdade: gera um _chat.txt no formato do iPhone
//  com ~13 meses de mensagens, risadas, emojis, áudios, fotos, figurinhas, ligações e textões.
//  Não entra no app da loja (só existe em DEBUG).
//

#if DEBUG
import Foundation

enum SampleChat {
    /// Escreve a conversa num arquivo temporário com o nome que o WhatsApp daria ("WhatsApp Chat - Bia.txt").
    static func makeFile(isGroup: Bool, endingOn lastDay: Date = .now) -> URL {
        let title = isGroup ? "Rolê de sexta" : "Bia"
        let url = FileManager.default.temporaryDirectory.appending(path: "WhatsApp Chat - \(title).txt")
        try? text(isGroup: isGroup, title: title, lastDay: lastDay).write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    // MARK: - Conteúdo

    private static let exporter = "Lu"
    /// Peso de cada pessoa: quanto maior, mais ela fala. No grupo, o Pedro é o fantasma.
    private static let duo: [(String, Int)] = [("Lu", 5), ("Bia", 6)]
    private static let group: [(String, Int)] = [("Lu", 5), ("Bia", 8), ("João", 4), ("Carol", 3), ("Pedro", 0)]

    private static let texts = [
        "bom diaaa", "tô chegando", "alguém viu o jogo ontem?", "vamos marcar aquele café",
        "kkkkkkkkk", "KKKKKKKKKKKK não acredito", "hahahaha para", "kkkk morri", "rsrs",
        "mds que vergonha 😂", "amo vocês ❤️", "partiu praia 🏖️", "tô morta de sono 😴",
        "que fome 🍕", "pizza hoje?", "sextou 🎉", "bora bora", "chegueiii", "saudade de vcs 🥹",
        "vocês não vão acreditar no que aconteceu", "fofoca nova 👀", "me liga quando puder",
        "esqueci o guarda-chuva de novo", "o ônibus atrasou", "café é vida ☕", "série nova no streaming",
        "terminei o livro finalmente 📚", "academia amanhã cedo 💪", "choveu demais aqui",
        "😂😂😂", "🔥🔥", "❤️", "👀", "manda foto!", "que lindo", "parabéns!!! 🎂", "boa noite 🌙",
    ]

    private static let longTexts = [
        "Gente, preciso contar com calma: hoje de manhã saí atrasada, esqueci a chave, voltei, o elevador quebrou, desci de escada, peguei o ônibus errado e ainda assim cheguei antes do chefe. Sorte ou destino? Não sei, mas vou jogar na loteria.",
        "Pensando aqui no fim de semana: a gente podia ir naquele restaurante novo, depois passear no parque e terminar vendo filme em casa. Quem topa? Eu levo a pipoca, alguém leva o refri e a Bia escolhe o filme porque ela sempre escolhe bem.",
    ]

    private static let media = ["‎áudio ocultado", "‎imagem ocultada", "‎figurinha omitida", "‎vídeo oculto"]

    private static func text(isGroup: Bool, title: String, lastDay: Date) -> String {
        var rng = SeededGenerator(seed: isGroup ? 7 : 3)
        let calendar = ChatCalendar.calendar
        let people = isGroup ? group : duo
        let firstDay = calendar.date(byAdding: .day, value: -400, to: calendar.startOfDay(for: lastDay))!
        var lines: [String] = []

        if isGroup {
            lines.append(line(firstDay, hour: 9, minute: 0, "\(title): ‎Lu criou o grupo “\(title)”"))
            lines.append(line(firstDay, hour: 9, minute: 1, "\(title): ‎Lu adicionou Bia, João, Carol e Pedro"))
        }

        for offset in 0...400 {
            let day = calendar.date(byAdding: .day, value: offset, to: firstDay)!
            // Alguns dias sem conversa, para a sequência não ser o ano inteiro.
            guard Int.random(in: 0..<10, using: &rng) > 1 else { continue }
            let count = Int.random(in: 3...(isGroup ? 30 : 20), using: &rng)
            let times = (0..<count).map { _ in randomTime(using: &rng) }.sorted { $0.0 * 60 + $0.1 < $1.0 * 60 + $1.1 }

            for (hour, minute) in times {
                let author = pick(people, using: &rng)
                let roll = Int.random(in: 0..<100, using: &rng)
                let body: String = switch roll {
                case 0..<12: media.randomElement(using: &rng)!
                case 12..<14: longTexts.randomElement(using: &rng)!
                default: texts.randomElement(using: &rng)!
                }
                lines.append(line(day, hour: hour, minute: minute, "\(author): \(body)"))
            }

            // Ligação de vez em quando.
            if Int.random(in: 0..<12, using: &rng) == 0 {
                let caller = pick(people, using: &rng)
                let call = [
                    "‎Chamada de voz, ‎\(Int.random(in: 1...40, using: &rng)) min",
                    "‎Chamada de vídeo, ‎\(Int.random(in: 5...90, using: &rng)) min",
                    "‎Chamada de voz perdida",
                ].randomElement(using: &rng)!
                lines.append(line(day, hour: 21, minute: 30, "\(caller): \(call)"))
            }
        }

        // O fantasma do grupo aparece duas vezes no ano. E quem exportou apagou uma mensagem.
        if isGroup {
            lines.append(line(calendar.date(byAdding: .day, value: 120, to: firstDay)!, hour: 23, minute: 59, "Pedro: oi sumidos"))
            lines.append(line(calendar.date(byAdding: .day, value: 390, to: firstDay)!, hour: 23, minute: 59, "Pedro: kkkk"))
        }
        lines.append(line(calendar.date(byAdding: .day, value: 395, to: firstDay)!, hour: 23, minute: 58, "\(exporter): ‎Você apagou esta mensagem."))

        return lines.joined(separator: "\n")
    }

    // MARK: - Ajudantes

    private static func line(_ day: Date, hour: Int, minute: Int, _ body: String) -> String {
        let parts = ChatCalendar.calendar.dateComponents([.day, .month, .year], from: day)
        return String(format: "[%02d/%02d/%04d, %02d:%02d:%02d] ", parts.day!, parts.month!, parts.year!, hour, minute, 0) + body
    }

    /// Mais conversa à noite, um pouco de madrugada.
    private static func randomTime(using rng: inout SeededGenerator) -> (Int, Int) {
        let hours = [0, 1, 7, 8, 9, 12, 13, 18, 19, 20, 21, 21, 22, 22, 22, 23, 23]
        return (hours.randomElement(using: &rng)!, Int.random(in: 0..<60, using: &rng))
    }

    private static func pick(_ people: [(String, Int)], using rng: inout SeededGenerator) -> String {
        let total = people.reduce(0) { $0 + $1.1 }
        var roll = Int.random(in: 0..<total, using: &rng)
        for (name, weight) in people {
            if roll < weight { return name }
            roll -= weight
        }
        return people[0].0
    }

    /// Mesma conversa a cada vez, para comparar os testes.
    private struct SeededGenerator: RandomNumberGenerator {
        var state: UInt64
        init(seed: UInt64) { state = seed }

        mutating func next() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
    }
}
#endif
