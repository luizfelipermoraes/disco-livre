// Fotografa todas as telas com os mesmos dados do Figma, em claro e escuro, sem tocar no disco.
//   app/testes/fotos.sh <pasta>            folha com todas as telas, em claro e escuro
//   app/testes/fotos.sh assets leiame      as imagens do README
import SwiftUI

@main @MainActor
enum Fotos {
    static let casa = CLI.casa
    static func kb(_ gb: Double) -> Int64 { Int64(gb * 1e9 / 1024) }
    static func item(_ nome: String, _ gb: Double, nivel: String = "seguro", quem: String = "") -> ItemLimpeza {
        ItemLimpeza(id: nome, nivel: nivel, kb: kb(gb), quem: quem, nome: nome, desc: nome, nota: "", lixeira: nivel != "seguro")
    }

    static func base(livre: Double = 34.4) -> Estado {
        let e = Estado()
        e.leve = Leve(livre: kb(livre), total: kb(245.1), metaGb: 20, vigilancia: true, autoLimpeza: false)
        e.medidas = [("/Library", 53.8), ("", 36.9), ("s", 24.9), ("/Desktop", 20.8), ("/.claude", 11.5), ("/Music", 8.8)]
            .map { Medida(kb: kb($0.1), cam: $0.0.isEmpty ? "/Applications" : $0.0 == "s" ? "/System" : casa + $0.0) }
        e.grupos = Grupo.juntar([item("Codex", 3.9), item("Chrome", 1.0), item("npm", 0.78), item("Logs", 0.41), item("Spotify", 0.21),
                                 item("Instaladores", 1.6, nivel: "revisar"), item("Figma", 0.3, quem: "Figma")])
        e.marcados = Set(e.grupos!.filter { $0.seguro && $0.aberto == nil }.map(\.id))
        e.iniciaComMac = true
        return e
    }

    static func main() {
        let destino = CommandLine.arguments[1]
        if CommandLine.arguments.dropFirst(2).first == "leiame" { return leiame(destino) }
        var telas: [(String, Estado)] = [("disco", base())]
        var e = base(); e.pilha = [.init(pasta: Fatia(nome: "Aplicativos", kb: kb(36.9), cam: "/Applications", tipo: .pasta), dentro:
            [("Photoshop", 6.7), ("InDesign", 3.5), ("Illustrator", 3.4), ("Logic Pro", 3.1), ("Cinema 4D", 2.0), ("VS Code", 1.7)]
                .map { Fatia(nome: $0.0, kb: kb($0.1), cam: "/x/" + $0.0, tipo: .arquivo) } + [Fatia(nome: "Outros", kb: kb(16.5), cam: "", tipo: .outros)])]
        telas.append(("pasta", e))
        telas.append(("abaixo", base(livre: 12)))
        telas.append(("critico", base(livre: 6)))
        e = base(); e.tela = .limpeza; telas.append(("limpeza", e))
        e = base(); e.tela = .limpeza; e.limpando = true; e.feitos = ["Codex"]; telas.append(("limpando", e))
        e = base(livre: 40.7); e.ganho = kb(6.3); e.grupos = []; telas.append(("depois", e))
        e = base(); e.grupos = []; telas.append(("nada a limpar", e))
        e = base(); e.medindo = 0.62; telas.append(("medindo", e))
        e = base(); e.acesso = false; telas.append(("sem-acesso", e))
        e = base(); e.tela = .ajustes; telas.append(("ajustes", e))
        e = base(); e.novaVersao = "2.3.0"; telas.append(("versão nova", e))
        e = base(); e.tela = .ajustes; e.novaVersao = "2.3.0"; telas.append(("ajustes com versão nova", e))
        e = base(); e.tela = .ajustes; e.novaVersao = "2.3.0"; e.atualizacao = .falhou; telas.append(("não atualizou", e))
        for escuro in [false, true] {
            NSApplication.shared.appearance = NSAppearance(named: escuro ? .darkAqua : .aqua)
            let folha = VStack(alignment: .leading, spacing: 24) {
                ForEach(0..<(telas.count + 2) / 3, id: \.self) { l in
                    HStack(alignment: .top, spacing: 24) {
                        ForEach(0..<min(3, telas.count - l * 3), id: \.self) { c in
                            PainelView().environmentObject(telas[l * 3 + c].1)
                                .frame(height: telas[l * 3 + c].1.tela == .ajustes ? Painel.alturaAjustes : Painel.altura)
                                .background(escuro ? Color(white: 0.118) : Color(white: 0.965))
                                .clipShape(RoundedRectangle(cornerRadius: Painel.canto, style: .continuous))
                        }
                    }
                }
            }
            .padding(24).background(escuro ? Color.black : Color(white: 0.9)).environment(\.colorScheme, escuro ? .dark : .light)
            let r = ImageRenderer(content: folha)
            r.scale = 2
            if let i = r.cgImage {
                try! NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])!
                    .write(to: URL(fileURLWithPath: "\(destino)/telas-\(escuro ? "escuro" : "claro").png"))
            }
        }
    }

    // MARK: - README

    /// Um disco inventado, com pastas que todo Mac tem.
    static func exemplo() -> Estado {
        let e = base()
        e.leve = Leve(livre: kb(68.2), total: kb(494.4), metaGb: 30, vigilancia: true, autoLimpeza: false)
        e.medidas = [("/Movies", 121.6), ("/Library", 88.4), ("", 73.9), ("/Pictures", 52.3), ("/Downloads", 31.7), ("s", 24.9)]
            .map { Medida(kb: kb($0.1), cam: $0.0.isEmpty ? "/Applications" : $0.0 == "s" ? "/System" : casa + $0.0) }
        e.grupos = Grupo.juntar([item("Camera Raw", 8.0), item("Xcode", 4.6), item("Chrome", 2.4), item("npm", 1.1), item("Logs", 0.62),
                                 item("Instaladores", 3.2, nivel: "revisar"), item("Spotify", 1.3, quem: "Spotify")])
        e.marcados = Set(e.grupos!.filter { $0.seguro && $0.aberto == nil }.map(\.id))
        return e
    }

    static func leiame(_ destino: String) {
        let pasta = exemplo()
        pasta.pilha = [.init(pasta: Fatia(nome: "Aplicativos", kb: kb(73.9), cam: "/Applications", tipo: .pasta), dentro:
            [("Xcode", 14.8), ("Logic Pro", 9.2), ("Photoshop", 6.7), ("DaVinci Resolve", 6.1), ("Final Cut Pro", 5.4), ("Lightroom", 3.3)]
                .map { Fatia(nome: $0.0, kb: kb($0.1), cam: "/x/" + $0.0, tipo: .arquivo) } + [Fatia(nome: "Outros", kb: kb(28.4), cam: "", tipo: .outros)])]
        let limpeza = exemplo(); limpeza.tela = .limpeza
        let limpando = exemplo(); limpando.tela = .limpeza; limpando.limpando = true; limpando.feitos = ["Camera Raw"]
        let ajustes = exemplo(); ajustes.tela = .ajustes
        for escuro in [false, true] {
            let tema = escuro ? "escuro" : "claro"
            foto([exemplo(), limpeza], escuro, "\(destino)/painel-\(tema).png")
            foto([pasta, limpando, ajustes], escuro, "\(destino)/telas-\(tema).png")
        }
    }

    /// Painéis lado a lado, com a sombra da janela e o fundo transparente.
    static func foto(_ telas: [Estado], _ escuro: Bool, _ arquivo: String) {
        NSApplication.shared.appearance = NSAppearance(named: escuro ? .darkAqua : .aqua)
        let forma = RoundedRectangle(cornerRadius: Painel.canto, style: .continuous)
        let folha = HStack(alignment: .top, spacing: 28) {
            ForEach(telas.indices, id: \.self) { i in
                PainelView().environmentObject(telas[i])
                    .frame(height: telas[i].tela == .ajustes ? Painel.alturaAjustes : Painel.altura)
                    .background(escuro ? Color(white: 0.118) : Color(white: 0.985))
                    .clipShape(forma)
                    .overlay(forma.strokeBorder(Cor.borda, lineWidth: 1))
                    .background(forma.fill(.black).shadow(color: .black.opacity(escuro ? 0.5 : 0.2), radius: 14, y: 6).padding(1))
            }
        }
        .padding(28).environment(\.colorScheme, escuro ? .dark : .light)
        let r = ImageRenderer(content: folha)
        r.scale = 2
        try! NSBitmapImageRep(cgImage: r.cgImage!).representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: arquivo))
    }
}
