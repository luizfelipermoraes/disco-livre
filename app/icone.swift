// Gera o ícone do app (AppIcon.iconset) — usado pelo build.sh, junto com Marca.swift.
import AppKit

func cor(_ hex: UInt32) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func pintar(_ g: CGContext, _ forma: CGPath, _ cima: UInt32, _ baixo: UInt32) {
    let r = forma.boundingBox
    let grad = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [cor(cima), cor(baixo)] as CFArray, locations: nil)!
    g.saveGState()
    g.addPath(forma); g.clip()
    g.drawLinearGradient(grad, start: CGPoint(x: 0, y: r.minY), end: CGPoint(x: 0, y: r.maxY), options: [])
    g.restoreGState()
}

/// Desenha na grade da Apple: 1024 com a peça de 824 no meio.
func desenhar(_ g: CGContext, px: Int) {
    g.translateBy(x: 0, y: CGFloat(px)); g.scaleBy(x: CGFloat(px) / 1024, y: -CGFloat(px) / 1024)
    let caixa = CGRect(x: 100, y: 100, width: 824, height: 824)
    let peca = CGPath(roundedRect: caixa, cornerWidth: 185.4, cornerHeight: 185.4, transform: nil)
    g.saveGState()
    g.setShadow(offset: CGSize(width: 0, height: -10 * CGFloat(px) / 1024), blur: 22 * CGFloat(px) / 1024, color: CGColor(gray: 0, alpha: 0.28))
    g.addPath(peca); g.setFillColor(cor(0xF2F2F5)); g.fillPath()
    g.restoreGState()
    pintar(g, peca, 0xFFFFFF, 0xE6E6EA)
    g.translateBy(x: 100, y: 100); g.scaleBy(x: 824 / 256, y: 824 / 256)
    let corte = px <= 32 ? Marca.pequeno : Marca.grande
    pintar(g, Marca.disco(corte), 0x4C4C50, 0x2A2A2C)
    pintar(g, Marca.bloco(corte), 0xFFDC4A, 0xFFC300)
}

@main
enum Icone {
    static func main() {
        let destino = CommandLine.arguments[1]
        for (nome, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64), ("128x128", 128), ("128x128@2x", 256),
                           ("256x256", 256), ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
            let g = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            desenhar(g, px: px)
            let rep = NSBitmapImageRep(cgImage: g.makeImage()!)
            try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(destino)/icon_\(nome).png"))
        }
    }
}
