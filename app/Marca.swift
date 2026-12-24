// O desenho da marca: um disco com o canto recortado e um bloco no lugar.
// Usado no ícone do app (icone.swift) e na barra de menus. Grade de 256, y pra baixo, como no Figma.
import AppKit

enum Marca {
    /// Três cortes do mesmo desenho: quanto menor o tamanho final, maior o vão.
    struct Corte { var raio, vao, canto, cantoFora: CGFloat; var concavo: CGFloat? = nil }
    static let grande = Corte(raio: 82, vao: 11, canto: 9, cantoFora: 22)
    static let pequeno = Corte(raio: 88, vao: 16, canto: 8, cantoFora: 18)
    /// Na barra de menus, 256 = 18 pt. Raio de 8 pt e vão de 2 pt põem as bordas retas em pixels inteiros.
    /// O canto de dentro é quase vivo: redondo, em contorno, o disco vira uma lua.
    static let barra = Corte(raio: 8 * pt, vao: 2 * pt, canto: 0.9 * pt, cantoFora: 2.4 * pt, concavo: 0.6 * pt)
    static let traco: CGFloat = 1.5 * pt
    private static let pt: CGFloat = 256 / 18

    private static let c: CGFloat = 128

    static func disco(_ k: Corte) -> CGPath {
        let a = c - k.vao / 2, b = c + k.vao / 2, r = k.canto
        let ex = a - r - c, ey = sqrt(pow(k.raio - r, 2) - ex * ex)   // centro do canto arredondado, no topo
        let p = CGMutablePath()
        let concavo = k.concavo ?? r + k.vao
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

    /// O "!" que entra no lugar do bloco quando o espaço está abaixo da meta.
    static func alerta() -> CGPath {
        let x = 13.5 * pt, l = 1.75 * pt, r = 1.1 * pt
        let p = CGMutablePath()
        p.addRoundedRect(in: CGRect(x: x - l / 2, y: 1 * pt, width: l, height: 4.1 * pt), cornerWidth: l / 2, cornerHeight: l / 2)
        p.addEllipse(in: CGRect(x: x - r, y: 8 * pt - 2 * r, width: 2 * r, height: 2 * r))
        return p
    }

    /// Contorno por dentro da forma: recorta nela e traça com o dobro da largura.
    private static func contornar(_ g: CGContext, _ forma: CGPath) {
        g.saveGState()
        g.addPath(forma); g.clip()
        g.addPath(forma); g.setLineWidth(traco * 2); g.setLineJoin(.round); g.strokePath()
        g.restoreGState()
    }

    /// Ícone da barra de menus, 18 pt, que o macOS pinta conforme o fundo.
    static func simbolo(alerta abaixo: Bool) -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            guard let g = NSGraphicsContext.current?.cgContext else { return false }
            g.scaleBy(x: 18 / 256, y: 18 / 256)
            g.setFillColor(.black)
            g.setStrokeColor(.black)
            contornar(g, disco(barra))
            if abaixo { g.addPath(alerta()); g.fillPath() } else { contornar(g, bloco(barra)) }
            return true
        }
        img.isTemplate = true
        img.accessibilityDescription = abaixo ? "Disco Livre, abaixo da meta" : "Disco Livre"
        return img
    }
}
