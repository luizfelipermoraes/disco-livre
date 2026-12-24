// Usa o app de verdade, clicando de dentro dele: limpar, parar, entrar numa pasta, medir de novo e mudar a meta.
// Roda por fluxo.sh, sempre em simulação e com uma pasta pessoal falsa.
import AppKit
import SwiftUI

@main @MainActor
enum Fluxo {
    static let app = AppDelegate()
    static var e: Estado { app.estado }
    static var falhas = 0
    static let destino = CommandLine.arguments[1]

    static func confere(_ nome: String, _ ok: Bool) { print(ok ? "✓" : "✗", nome); if !ok { falhas += 1 } }

    static func ate(_ seg: Double, _ cond: () -> Bool) async -> Bool {
        let fim = Date().addingTimeInterval(seg)
        while !cond() { if Date() > fim { return false }; try? await Task.sleep(nanoseconds: 50_000_000) }
        return true
    }

    /// Clica num ponto do painel, contado do canto superior esquerdo.
    static func clicar(_ x: CGFloat, _ y: CGFloat) async {
        let p = NSPoint(x: x, y: app.painel.frame.height - y)
        for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let ev = NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                        windowNumber: app.painel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
            app.painel.sendEvent(ev)
            try? await Task.sleep(nanoseconds: 40_000_000)
        }
        try? await Task.sleep(nanoseconds: 350_000_000)
    }

    static func foto(_ nome: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        p.arguments = ["-x", "-o", "-l", "\(app.painel.windowNumber)", "\(destino)/\(nome).png"]
        try? p.run(); p.waitUntilExit()
    }

    // ── câmera lenta: DISCO_LIVRE_QUADROS=1 DISCO_LIVRE_RITMO=8 ──

    /// Fotografa uma transição em `n` quadros.
    static func filmar(_ nome: String, _ n: Int = 7, _ acao: () async -> Void) async {
        await acao()
        for i in 0..<n { foto("\(nome)-\(i)"); try? await Task.sleep(nanoseconds: 200_000_000) }
        try? await Task.sleep(nanoseconds: 1_500_000_000)
    }

    static func tocar(_ x: CGFloat, _ y: CGFloat, soltar: Bool = true) {
        let p = NSPoint(x: x, y: app.painel.frame.height - y)
        for t in soltar ? [NSEvent.EventType.leftMouseDown, .leftMouseUp] : [.leftMouseDown] {
            app.painel.sendEvent(NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                    windowNumber: app.painel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
        }
    }

    static func quadros() async {
        _ = await ate(50) { e.medindo ?? 0 > 0.5 }
        await filmar("a-mapa-surge", 8) { _ = await ate(50) { e.medidas != nil && e.medindo == nil } }
        _ = await ate(50) { e.grupos != nil }
        if ProcessInfo.processInfo.environment["DISCO_LIVRE_QUADROS"] == "aperto" {
            for (n, x, y) in [("bloco", 40, 100), ("limpar", 290, 324), ("ajustes", 33, 324)] as [(String, CGFloat, CGFloat)] {
                tocar(x, y, soltar: false); try? await Task.sleep(nanoseconds: 600_000_000); foto("aperto-\(n)")
                // solta fora: não conta como clique
                app.painel.sendEvent(NSEvent.mouseEvent(with: .leftMouseDragged, location: NSPoint(x: 170, y: 345), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: app.painel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
                app.painel.sendEvent(NSEvent.mouseEvent(with: .leftMouseUp, location: NSPoint(x: 170, y: 345), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: app.painel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 0)!)
                try? await Task.sleep(nanoseconds: 500_000_000)
            }
            print("ficou na tela inicial:", e.tela == .disco && e.pilha.isEmpty)
            exit(0)
        }
        if let m = app.monitor { NSEvent.removeMonitor(m); app.monitor = nil }
        await filmar("b-entra-na-pasta") { tocar(40, 100) }
        await filmar("c-volta") { tocar(28, 28) }
        await filmar("d-ajustes") { tocar(33, 324) }
        await filmar("e-sai-dos-ajustes") { tocar(28, 28) }
        await filmar("f-limpeza") { tocar(290, 324) }
        await filmar("g-desmarca", 5) { tocar(40, 200) }
        tocar(40, 200); try? await Task.sleep(nanoseconds: 2_000_000_000)
        await filmar("h-limpando", 8) { tocar(290, 324); _ = await ate(10) { !e.feitos.isEmpty } }
        await filmar("i-depois", 12) { _ = await ate(20) { e.tela == .disco } }
        exit(0)
    }

    static func roteiro() async {
        confere("abre com o mapa e a análise", await ate(50) { e.medidas != nil && e.medindo == nil && e.grupos != nil })
        try? await Task.sleep(nanoseconds: 400_000_000)
        if let m = app.monitor { NSEvent.removeMonitor(m); app.monitor = nil }   // cliques de quem usa o Mac não fecham o painel do teste
        if !app.aberto { app.abrir(); if let m = app.monitor { NSEvent.removeMonitor(m); app.monitor = nil } }
        foto("1-disco")
        let todos = e.escolhidos.count
        await clicar(290, 324)
        confere("Limpar… abre a Limpeza sem apagar", e.tela == .limpeza && !e.limpando)
        await clicar(290, 324)
        confere("clique duplo não apaga", !e.limpando)
        try? await Task.sleep(nanoseconds: 400_000_000)
        foto("2-limpeza")
        await clicar(40, 200)
        confere("clicar no bloco desmarca", e.escolhidos.count == todos - 1)
        await clicar(40, 200)
        confere("clicar de novo marca", e.escolhidos.count == todos)

        await clicar(290, 324)
        confere("Limpar começa", e.limpando)
        _ = await ate(10) { e.feitos.count >= 2 }
        try? await Task.sleep(nanoseconds: 300_000_000)
        foto("3-limpando")
        await clicar(300, 324)
        confere("Parar encerra em até 3 s", await ate(3) { !e.limpando })
        confere("parou antes do fim (\(e.feitos.count) de \(todos))", e.feitos.count < todos)
        confere("volta ao mapa com o que ganhou", await ate(2) { e.tela == .disco && (e.ganho ?? 0) > 0 })
        foto("4-depois")

        let f = e.fatias[0]
        await clicar(40, 100)
        confere("entra em \(f.nome)", e.pilha.last?.pasta == f)
        _ = await ate(10) { e.pilha.last?.dentro != nil }
        try? await Task.sleep(nanoseconds: 300_000_000)
        foto("5-pasta")
        await clicar(28, 28)
        confere("volta da pasta", e.pilha.isEmpty)

        _ = await ate(40) { e.grupos != nil }
        _ = await ate(40) { !e.medindoAgora }   // a medição automática depois da limpeza
        try? await Task.sleep(nanoseconds: 500_000_000)
        await clicar(73, 324)
        confere("⟳ mede de novo", await ate(2) { e.medindo != nil })
        confere("mostra o andamento", await ate(5) { (e.medindo ?? 0) > 0.2 })
        foto("6-medindo")
        let antes = e.medidas?.count
        await clicar(300, 324)
        confere("Parar cancela a medição em até 3 s", await ate(3) { e.medindo == nil })
        confere("e mantém o mapa anterior", e.medidas?.count == antes)

        await clicar(33, 324)
        confere("abre os Ajustes na altura certa", e.tela == .ajustes && app.painel.frame.height == Painel.alturaAjustes)
        confere("avisa da versão nova", e.novaVersao == "99.0.0")
        foto("7-ajustes")
        await clicar(280, 28)
        confere("Atualizar que falha oferece tentar de novo", await ate(8) { e.atualizacao == .falhou })
        try? await Task.sleep(nanoseconds: 300_000_000)
        foto("8-tentar-de-novo")
        let meta = e.leve?.metaGb ?? 0
        await clicar(302, 76)
        confere("+ sobe a meta de 5 em 5", e.leve?.metaGb == meta + 5)
        try? await Task.sleep(nanoseconds: 900_000_000)
        await e.atualizar()
        confere("e a meta fica gravada", e.leve?.metaGb == meta + 5)
        app.painel.cancelOperation(nil)
        try? await Task.sleep(nanoseconds: 300_000_000)
        confere("Esc volta", e.tela == .disco && app.aberto)
        app.painel.cancelOperation(nil)
        confere("Esc fecha", !app.aberto)
        print(falhas == 0 ? "tudo certo" : "\(falhas) falha(s)")
        exit(falhas == 0 ? 0 : 1)
    }

    static func main() {
        NSApplication.shared.setActivationPolicy(.accessory)
        NSApplication.shared.delegate = app
        Task { if ProcessInfo.processInfo.environment["DISCO_LIVRE_QUADROS"] != nil { await quadros() } else { await roteiro() } }
        NSApplication.shared.run()
    }
}
