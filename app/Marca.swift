// O desenho da marca: um disco com o canto recortado e um bloco no lugar.
// É o ícone do app (icone.swift), em grade de 256, y pra baixo, como no Figma. A barra de menus usa a mesma ideia, em contorno.
import AppKit

enum Marca {
    /// Dois cortes do mesmo desenho: quanto menor o tamanho final, maior o vão.
    struct Corte { var raio, vao, canto, cantoFora: CGFloat }
    static let grande = Corte(raio: 82, vao: 11, canto: 9, cantoFora: 22)
    static let pequeno = Corte(raio: 88, vao: 16, canto: 8, cantoFora: 18)

    private static let c: CGFloat = 128

    static func disco(_ k: Corte) -> CGPath {
        let a = c - k.vao / 2, b = c + k.vao / 2, r = k.canto
        let ex = a - r - c, ey = sqrt(pow(k.raio - r, 2) - ex * ex)   // centro do canto arredondado, no topo
        let p = CGMutablePath()
        let concavo = r + k.vao
        let angulo = atan2(-ey, ex)
        p.move(to: CGPoint(x: a, y: b - concavo))
        p.addLine(to: CGPoint(x: a, y: c - ey))
        p.addArc(center: CGPoint(x: c + ex, y: c - ey), radius: r, startAngle: 0, endAngle: angulo, clockwise: true)
        p.addArc(center: CGPoint(x: c, y: c), radius: k.raio, startAngle: angulo, endAngle: -.pi / 2 - angulo - 2 * .pi, clockwise: true)
        p.addArc(center: CGPoint(x: c + ey, y: c - ex), radius: r, startAngle: -.pi / 2 - angulo, endAngle: -.pi / 2, clockwise: true)
        p.addLine(to: CGPoint(x: a + concavo, y: b))
        p.addArc(center: CGPoint(x: a + concavo, y: b - concavo), radius: concavo, startAngle: .pi / 2, endAngle: .pi, clockwise: false)
        p.closeSubpath()
        return p
    }

    static func bloco(_ k: Corte) -> CGPath {
        let b = c + k.vao / 2, a = c - k.vao / 2, topo = c - k.raio, dir = c + k.raio
        let p = CGMutablePath()
        p.move(to: CGPoint(x: b + k.canto, y: topo))
        p.addArc(tangent1End: CGPoint(x: dir, y: topo), tangent2End: CGPoint(x: dir, y: a), radius: k.cantoFora)
        p.addArc(tangent1End: CGPoint(x: dir, y: a), tangent2End: CGPoint(x: b, y: a), radius: k.canto)
        p.addArc(tangent1End: CGPoint(x: b, y: a), tangent2End: CGPoint(x: b, y: topo), radius: k.canto)
        p.addArc(tangent1End: CGPoint(x: b, y: topo), tangent2End: CGPoint(x: dir, y: topo), radius: k.canto)
        p.closeSubpath()
        return p
    }

    // ── barra de menus, em 18 pt ──

    /// O bloco solto, no canto de cima. É ele que muda de cor quando falta espaço.
    static let solto = CGRect(x: 10.5, y: 2, width: 5.5, height: 5.5)
    static let raioSolto: CGFloat = 1.6

    /// O macOS pinta o ícone de preto ou branco conforme o fundo. Quando falta espaço, ele sai sem o bloco solto,
    /// que é desenhado por cima, na cor do nível (BlocoDaBarra).
    static func simbolo(_ nivel: Nivel) -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            let cantos: [(CGFloat, CGFloat, CGFloat)] = [(8.25, 2.75, 1.25), (8.25, 9.75, 1.25), (15.25, 9.75, 1.25),
                                                         (15.25, 15.25, 2.75), (2.75, 15.25, 2.75), (2.75, 2.75, 2.75)]
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 5.5, y: 2.75))
            for (i, k) in cantos.enumerated() {
                let seg = cantos[(i + 1) % cantos.count]
                p.addArc(tangent1End: CGPoint(x: k.0, y: k.1), tangent2End: CGPoint(x: seg.0, y: seg.1), radius: k.2)
            }
            p.closeSubpath()
            g.setStrokeColor(.black); g.setLineWidth(1.5)
            g.addPath(p); g.strokePath()
            if nivel == .normal {
                g.setFillColor(.black)
                g.addPath(CGPath(roundedRect: solto, cornerWidth: raioSolto, cornerHeight: raioSolto, transform: nil)); g.fillPath()
            }
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = ["DiskGrid", "DiskGrid, abaixo da meta", "DiskGrid, espaço crítico"][nivel.rawValue]
        return img
    }
}

/// Quanto espaço resta em relação à meta. Crítico é menos da metade dela.
enum Nivel: Int { case normal, abaixo, critico }

/// A cor do bloco solto, por cima do ícone da barra. Fica fora da imagem para o macOS continuar pintando o resto.
final class BlocoDaBarra: NSView {
    var nivel = Nivel.normal { didSet { isHidden = nivel == .normal; needsDisplay = true } }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }

    override func draw(_ r: NSRect) {
        guard nivel != .normal, let b = superview as? NSButton, let cel = b.cell as? NSButtonCell else { return }
        let i = convert(cel.imageRect(forBounds: b.bounds), from: b), s = Marca.solto
        let escuro = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let cor: (CGFloat, CGFloat, CGFloat) = nivel == .abaixo ? (escuro ? (255, 214, 10) : (240, 170, 0)) : (escuro ? (255, 69, 58) : (255, 59, 48))
        NSColor(srgbRed: cor.0 / 255, green: cor.1 / 255, blue: cor.2 / 255, alpha: 1).setFill()
        let y = isFlipped ? i.minY + s.minY : i.maxY - s.maxY
        NSBezierPath(roundedRect: NSRect(x: i.minX + s.minX, y: y, width: s.width, height: s.height), xRadius: Marca.raioSolto, yRadius: Marca.raioSolto).fill()
    }
}
