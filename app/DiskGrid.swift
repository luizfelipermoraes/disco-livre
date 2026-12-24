// DiskGrid — o disco como mapa, na barra de menus.
// Este arquivo cuida do ícone na barra e do painel. As telas estão em Telas.swift.
import AppKit
import SwiftUI

/// Painel sem moldura que recebe o teclado sem tirar o foco do app em uso.
final class JanelaPainel: NSPanel {
    var aoEsc: (() -> Void)?
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender: Any?) { aoEsc?() }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let estado = Estado()
    var item: NSStatusItem!
    var painel: JanelaPainel!
    var monitor: Any?
    var aberto = false
    let blocoDaBarra = BlocoDaBarra()
    var alvo = NSRect.zero, animando = false   // onde o painel está ou vai parar

    func applicationDidFinishLaunching(_ n: Notification) {
        if CLI.deTeste == nil, Instalador.trocarNome() { return }
        // Antes de tudo: é este pedido que põe o app na lista do Acesso Total ao Disco. Se ele tocar antes numa pasta
        // protegida (Mesa, Documentos), o macOS guarda a recusa até o app fechar e não o registra mais.
        _ = Estado.temAcesso()
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let b = item.button {
            b.image = Marca.simbolo(.normal)
            b.imagePosition = .imageLeading
            b.target = self
            b.action = #selector(clique)
            blocoDaBarra.frame = b.bounds
            blocoDaBarra.autoresizingMask = [.width, .height]
            b.addSubview(blocoDaBarra)
            b.sendAction(on: [.leftMouseDown, .rightMouseDown])
        }
        montarPainel()
        estado.aoMudar = { [weak self] in Task { @MainActor in self?.mudou() } }

        let peloLogin = abriuNoLogin()
        Task {
            if CLI.deTeste == nil { await Instalador.garantir() }
            if peloLogin { await estado.preparar() } else { abrir() }
            await estado.conferirVersao()
        }
        Timer.scheduledTimer(withTimeInterval: 600, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.estado.atualizar(); await self?.estado.conferirVersao() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        abrir()
        return false
    }

    /// Quem clicou no app quer ver o painel; no login ele fica quieto na barra.
    func abriuNoLogin() -> Bool {
        let ev = NSAppleEventManager.shared().currentAppleEvent
        return ev?.paramDescriptor(forKeyword: AEKeyword(keyAEPropData))?.enumCodeValue == AEKeyword(keyAELaunchedAsLogInItem)
    }

    // MARK: painel

    func montarPainel() {
        painel = JanelaPainel(contentRect: NSRect(x: 0, y: 0, width: Painel.largura, height: Painel.altura),
                              styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView], backing: .buffered, defer: true)
        painel.isOpaque = false
        painel.backgroundColor = .clear
        painel.hasShadow = true
        painel.level = .popUpMenu
        painel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary, .ignoresCycle]
        painel.isReleasedWhenClosed = false
        painel.hidesOnDeactivate = false
        painel.title = "DiskGrid"
        painel.aoEsc = { [weak self] in
            guard let self else { return }
            if self.estado.limpando || (self.estado.tela == .disco && self.estado.pilha.isEmpty) { self.fechar() } else { self.estado.voltar() }
        }

        let vidro = NSVisualEffectView()
        vidro.material = .popover
        vidro.blendingMode = .behindWindow
        vidro.state = .active
        vidro.maskImage = Self.mascara(Painel.canto)
        let host = NSHostingView(rootView: Moldura().environmentObject(estado))
        host.sizingOptions = []
        host.autoresizingMask = [.width, .height]
        vidro.addSubview(host)
        painel.contentView = vidro
        host.frame = vidro.bounds
    }

    /// Recorta o desfoque com o mesmo canto contínuo do painel.
    static func mascara(_ r: CGFloat) -> NSImage {
        let lado = r * 4
        let img = NSImage(size: NSSize(width: lado, height: lado), flipped: false) { q in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            g.addPath(RoundedRectangle(cornerRadius: r, style: .continuous).path(in: q).cgPath)
            g.setFillColor(.black)
            g.fillPath()
            return true
        }
        let c = lado / 2 - 1
        img.capInsets = NSEdgeInsets(top: c, left: c, bottom: c, right: c)
        img.resizingMode = .stretch
        return img
    }

    func quadro() -> NSRect {
        let h = estado.tela == .ajustes ? Painel.alturaAjustes : Painel.altura
        guard let tela = item.button?.window?.screen ?? NSScreen.main else { return painel.frame }
        var i = item.button.flatMap { b in b.window?.convertToScreen(b.convert(b.bounds, to: nil)) } ?? .zero
        // logo ao abrir, ou com a barra cheia, o ícone ainda não está em cima: usa o canto direito
        if i.width < 1 || i.maxY < tela.frame.maxY - 50 { i = NSRect(x: tela.visibleFrame.maxX, y: tela.visibleFrame.maxY, width: 0, height: 0) }
        let x = min(max(i.midX - Painel.largura / 2, tela.visibleFrame.minX + 12), tela.visibleFrame.maxX - Painel.largura - 12)
        let topo = min(i.minY, tela.visibleFrame.maxY) - 8
        return NSRect(x: x.rounded(), y: (topo - h).rounded(), width: Painel.largura, height: h)
    }

    func mudou() {
        if let l = estado.leve, let b = item.button {
            b.title = " " + tamanho(l.livre, casas: 0)
            b.image = Marca.simbolo(l.nivel)
            blocoDaBarra.nivel = l.nivel
        }
        let q = quadro()
        guard aberto, alvo != q else { return }
        let mudaAltura = alvo.height != q.height
        alvo = q
        guard mudaAltura || animando, !Mola.reduzir else {
            painel.setFrame(q, display: true, animate: false)
            painel.invalidateShadow()
            return
        }
        // Ajustes é mais baixo: a borda de baixo acompanha a troca de tela
        animando = true
        NSAnimationContext.runAnimationGroup({ c in
            c.duration = Mola.janela * Mola.ritmo
            c.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.8, 0.2, 1)
            painel.animator().setFrame(q, display: true)
        }) { [weak self] in
            Task { @MainActor in
                guard let self, self.alvo == q else { return }
                self.animando = false
                self.painel.invalidateShadow()
            }
        }
    }

    @objc func clique() { aberto ? fechar() : abrir() }

    func abrir() {
        Task { await estado.preparar() }
        guard !aberto else { return }
        aberto = true
        alvo = quadro()
        painel.setFrame(alvo, display: true)
        painel.alphaValue = 1
        painel.makeKeyAndOrderFront(nil)
        painel.invalidateShadow()
        DispatchQueue.main.async { self.item.button?.highlight(true) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.mudou() }   // o ícone pode ter mudado de lugar
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.fechar() }
        }
    }

    func fechar() {
        guard aberto else { return }
        aberto = false
        if let m = monitor { NSEvent.removeMonitor(m); monitor = nil }
        item.button?.highlight(false)
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.12; painel.animator().alphaValue = 0 }) { [weak self] in
            Task { @MainActor in
                guard let self, !self.aberto else { return }
                self.painel.orderOut(nil)
                self.estado.recolher()
            }
        }
    }
}

/// O fundo translúcido e a borda fina em volta das telas.
struct Moldura: View {
    var body: some View {
        PainelView()
            .background(Cor.painel)
            .clipShape(RoundedRectangle(cornerRadius: Painel.canto, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Painel.canto, style: .continuous).strokeBorder(Cor.borda, lineWidth: 0.5))
    }
}

#if !FOTOS
@main
enum DiskGridApp {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let delegate = MainActor.assumeIsolated { AppDelegate() }
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
#endif
