// Fotografa todas as telas com os mesmos dados do Figma, em claro e escuro, sem tocar no disco.
//   app/testes/fotos.sh <pasta>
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
        var telas: [(String, Estado)] = [("disco", base())]
        var e = base(); e.pilha = [.init(pasta: Fatia(nome: "Aplicativos", kb: kb(36.9), cam: "/Applications", tipo: .pasta), dentro:
            [("Photoshop", 6.7), ("InDesign", 3.5), ("Illustrator", 3.4), ("Logic Pro", 3.1), ("Cinema 4D", 2.0), ("VS Code", 1.7)]
                .map { Fatia(nome: $0.0, kb: kb($0.1), cam: "/x/" + $0.0, tipo: .arquivo) } + [Fatia(nome: "Outros", kb: kb(16.5), cam: "", tipo: .outros)])]
        telas.append(("pasta", e))
        telas.append(("abaixo", base(livre: 12)))
        e = base(); e.tela = .limpeza; telas.append(("limpeza", e))
        e = base(); e.tela = .limpeza; e.limpando = true; e.feitos = ["Codex"]; telas.append(("limpando", e))
        e = base(livre: 40.7); e.ganho = kb(6.3); e.grupos = []; telas.append(("depois", e))
        e = base(); e.medindo = 0.62; telas.append(("medindo", e))
        e = base(); e.acesso = false; telas.append(("sem-acesso", e))
        e = base(); e.tela = .ajustes; telas.append(("ajustes", e))
        for escuro in [false, true] {
            NSApplication.shared.appearance = NSAppearance(named: escuro ? .darkAqua : .aqua)
            let folha = VStack(alignment: .leading, spacing: 24) {
                ForEach(0..<3) { l in
                    HStack(alignment: .top, spacing: 24) {
                        ForEach(0..<3) { c in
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
}
