// Desenha o fundo da janela do .dmg (janela.png e janela@2x.png), usado pelo dmg.sh.
// O Finder põe por cima o app e a pasta Applications: os lugares estão em janela.py.
import AppKit

enum Janela {
    static let largura: CGFloat = 640, altura: CGFloat = 420
    static let fora: CGFloat = 20, vao: CGFloat = 10, canto: CGFloat = 22
    /// Em cima, a barra de título já dá espaço. Embaixo sobra o da barra de caminho, que o Finder mostra por cima se a pessoa a usa.
    static let topo: CGFloat = 8, base: CGFloat = 34
    static let icones: CGFloat = 116   // a linha do meio dos dois ícones
    static let meio = (largura - vao) / 2
    static let app = CGRect(x: fora, y: topo, width: meio - fora, height: 250)
    static let destino = CGRect(x: meio + vao, y: topo, width: meio - fora, height: 250)
    static let texto = CGRect(x: fora, y: app.maxY + vao, width: largura - 2 * fora, height: altura - base - app.maxY - vao)

    static func cor(_ hex: UInt32, _ alfa: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: alfa)
    }

    static func bloco(_ r: CGRect, _ c: NSColor, _ raio: CGFloat = canto) {
        c.setFill()
        NSBezierPath(cgPath: CantoContinuo.path(r, raio)).fill()
    }

    static func escrever(_ s: String, _ tam: CGFloat, _ peso: NSFont.Weight, _ c: NSColor, topo y: CGFloat) {
        let centro = NSMutableParagraphStyle(); centro.alignment = .center
        let a = NSAttributedString(string: s, attributes: [.font: NSFont.systemFont(ofSize: tam, weight: peso), .foregroundColor: c, .paragraphStyle: centro])
        a.draw(in: CGRect(x: texto.minX, y: y, width: texto.width, height: 60))
    }

    static func desenhar() {
        cor(0xFFFFFF).setFill(); CGRect(x: 0, y: 0, width: largura, height: 600).fill()   // sobra branca se a janela for mais alta
        bloco(app, cor(0xEBEBEE))
        bloco(destino, cor(0xFFCC00))
        bloco(texto, cor(0x2C2C2E))

        // a peça do meio liga os dois blocos
        let peca = CGRect(x: largura / 2 - 32, y: icones - 32, width: 64, height: 64)
        bloco(peca, cor(0xFFFFFF), 20)
        let seta = NSBezierPath()
        seta.move(to: CGPoint(x: peca.midX - 13, y: peca.midY)); seta.line(to: CGPoint(x: peca.midX + 13, y: peca.midY))
        seta.move(to: CGPoint(x: peca.midX + 4, y: peca.midY - 9)); seta.line(to: CGPoint(x: peca.midX + 13, y: peca.midY)); seta.line(to: CGPoint(x: peca.midX + 4, y: peca.midY + 9))
        seta.lineWidth = 2.5; seta.lineCapStyle = .round; seta.lineJoinStyle = .round
        cor(0x2C2C2E).setStroke(); seta.stroke()

        escrever("Arraste para instalar", 28, .semibold, .white, topo: texto.minY + 24)
        escrever("Se o macOS barrar: Ajustes › Privacidade e Segurança › Abrir Mesmo Assim", 13, .regular, cor(0xFFFFFF, 0.7), topo: texto.minY + 71)
    }
}

/// O canto contínuo da Apple, o mesmo do painel.
enum CantoContinuo {
    static func path(_ r: CGRect, _ raio: CGFloat) -> CGPath {
        let k = min(raio, min(r.width, r.height) / 2 / 1.528665)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        let (a, b, c, d) = (r.minX, r.maxX, r.minY, r.maxY)
        let q = CGMutablePath()
        q.move(to: p(a + 1.528665 * k, c))
        func canto(_ f: (CGFloat, CGFloat) -> CGPoint) {
            q.addLine(to: f(1.528665, 0))
            q.addCurve(to: f(0.631494, 0.074911), control1: f(1.088493, 0), control2: f(0.868407, 0))
            q.addCurve(to: f(0.074911, 0.631494), control1: f(0.372824, 0.169060), control2: f(0.169060, 0.372824))
            q.addCurve(to: f(0, 1.528665), control1: f(0, 0.868407), control2: f(0, 1.088493))
        }
        canto { p(b - $0 * k, c + $1 * k) }
        canto { p(b - $1 * k, d - $0 * k) }
        canto { p(a + $0 * k, d - $1 * k) }
        canto { p(a + $1 * k, c + $0 * k) }
        q.closeSubpath()
        return q
    }
}

@main
enum Fundo {
    static func main() {
        let destino = CommandLine.arguments[1]
        for (nome, escala) in [("janela", 1), ("janela@2x", 2)] {
            let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(Janela.largura) * escala, pixelsHigh: 600 * escala, bitsPerSample: 8,
                                       samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                .retagging(with: .sRGB)!
            let g = NSGraphicsContext(bitmapImageRep: rep)!.cgContext
            g.translateBy(x: 0, y: 600 * CGFloat(escala)); g.scaleBy(x: CGFloat(escala), y: -CGFloat(escala))
            NSGraphicsContext.current = NSGraphicsContext(cgContext: g, flipped: true)
            Janela.desenhar()
            NSGraphicsContext.current?.flushGraphics()
            rep.size = NSSize(width: Janela.largura, height: 600)
            try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(destino)/\(nome).png"))
        }
    }
}
