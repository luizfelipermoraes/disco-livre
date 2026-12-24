// O movimento do app: poucas molas, curtas, e sempre pra explicar alguma coisa
// (de onde a tela veio, o que está acontecendo, o que mudou). Com "Reduzir movimento" ligado, tudo vira um esmaecer.
import AppKit
import SwiftUI

enum Mola {
    #if FOTOS
    /// Nos testes dá pra ver em câmera lenta e simular o "Reduzir movimento".
    static let ritmo = Double(ProcessInfo.processInfo.environment["DISCO_LIVRE_RITMO"] ?? "") ?? 1
    private static let semMovimento = ProcessInfo.processInfo.environment["DISCO_LIVRE_SEM_MOVIMENTO"] != nil
    #else
    static let ritmo = 1.0
    private static let semMovimento = false
    #endif

    static var reduzir: Bool { semMovimento || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    private static func mola(_ r: Double, _ d: Double) -> Animation {
        (reduzir ? Animation.easeOut(duration: 0.15) : Animation.spring(response: r, dampingFraction: d)).speed(1 / ritmo)
    }

    /// Troca de tela, blocos que se reorganizam, números que rolam.
    static var tela: Animation { mola(0.34, 0.88) }
    /// Apertar e soltar.
    static var toque: Animation { mola(0.22, 0.72) }
    /// A marca de seleção, com um respiro no fim.
    static var marca: Animation { mola(0.28, 0.62) }
    /// Passar o mouse e trocar de cor.
    static var cor: Animation { Animation.easeOut(duration: 0.12).speed(1 / ritmo) }
    /// O que sai some rápido, pra não disputar com o que chega.
    static var sai: Animation { Animation.easeOut(duration: 0.1).speed(1 / ritmo) }
    static let janela = 0.26
}

// MARK: - Apertar

/// Afunda de leve enquanto está apertado.
struct Toque: ButtonStyle {
    var escala: CGFloat
    func makeBody(configuration c: Configuration) -> some View {
        c.label.scaleEffect(c.isPressed && !Mola.reduzir ? escala : 1).animation(Mola.toque, value: c.isPressed)
    }
}

extension View {
    /// O número rola até o valor novo.
    @ViewBuilder func rola(_ v: Double) -> some View {
        if Mola.reduzir {
            contentTransition(.opacity).animation(Mola.tela, value: v)
        } else if #available(macOS 14, *) {
            contentTransition(.numericText(value: v)).animation(Mola.tela, value: v)
        } else {
            contentTransition(.numericText()).animation(Mola.tela, value: v)
        }
    }

    /// Segurar o botão repete a ação.
    @ViewBuilder func repete() -> some View {
        if #available(macOS 14, *) { buttonRepeatBehavior(.enabled) } else { self }
    }
}

// MARK: - Transições

private struct Recorte: Shape {
    var r: CGRect, raio: CGFloat
    var animatableData: AnimatablePair<CGRect.AnimatableData, CGFloat> {
        get { AnimatablePair(r.animatableData, raio) }
        set { r.animatableData = newValue.first; raio = newValue.second }
    }
    func path(in _: CGRect) -> Path { Path(roundedRect: r, cornerRadius: max(raio, 0), style: .continuous) }
}

private struct Revelar: ViewModifier {
    var r: CGRect, raio: CGFloat, opaco: Double
    func body(content: Content) -> some View { content.clipShape(Recorte(r: r, raio: raio)).opacity(opaco) }
}

private struct Deslocar: ViewModifier {
    var x: CGFloat, opaco: Double
    func body(content: Content) -> some View { content.compositingGroup().offset(x: x).opacity(opaco) }
}

extension AnyTransition {
    /// Troca comum: a saída é rápida e a entrada, macia.
    static var troca: AnyTransition { .asymmetric(insertion: .opacity, removal: .opacity.animation(Mola.sai)) }

    /// O bloco clicado cresce até virar o mapa; ao voltar, encolhe pro lugar de onde saiu.
    static func abrir(de r: CGRect) -> AnyTransition {
        if Mola.reduzir { return .opacity }
        let cheio = Revelar(r: CGRect(origin: .zero, size: Painel.mapa), raio: 14, opaco: 1)
        return .asymmetric(insertion: .modifier(active: Revelar(r: r, raio: 4, opaco: 1), identity: cheio),
                           removal: .modifier(active: Revelar(r: r, raio: 4, opaco: 1), identity: cheio)
                                .combined(with: .opacity.animation(Mola.sai.speed(0.6))))
    }

    /// O título entra pelo lado de onde a tela vem.
    static func deslizar(_ x: CGFloat) -> AnyTransition {
        Mola.reduzir ? .troca : .asymmetric(insertion: .modifier(active: Deslocar(x: x, opaco: 0), identity: Deslocar(x: 0, opaco: 1)),
                                            removal: .opacity.animation(Mola.sai))
    }

    /// Bloco que surge no mapa, um logo depois do outro. O bloco é desenhado deslocado, então o centro dele fica fora do próprio quadro.
    static func surgir(_ i: Int, _ r: CGRect) -> AnyTransition {
        if Mola.reduzir { return .opacity }
        return .asymmetric(insertion: .scale(scale: 0.94, anchor: centro(r)).combined(with: .opacity)
                                .animation(Mola.tela.delay(Double(min(i, 8)) * 0.025 * Mola.ritmo)),
                           removal: .opacity)
    }

    /// Bloco limpo: encolhe e some.
    static func sumir(_ r: CGRect) -> AnyTransition {
        Mola.reduzir ? .opacity : .asymmetric(insertion: .opacity, removal: .scale(scale: 0.86, anchor: centro(r)).combined(with: .opacity))
    }

    private static func centro(_ r: CGRect) -> UnitPoint { UnitPoint(x: r.midX / max(r.width, 1), y: r.midY / max(r.height, 1)) }
}
