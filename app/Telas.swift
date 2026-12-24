// As telas do painel, conforme o Figma (página "Rodada 6").
import SwiftUI

// MARK: - Cores e medidas

enum Cor {
    private static func par(_ claro: UInt32, _ a: CGFloat = 1, escuro: UInt32, _ b: CGFloat = 1) -> Color {
        func c(_ h: UInt32, _ a: CGFloat) -> NSColor {
            NSColor(srgbRed: CGFloat(h >> 16 & 255) / 255, green: CGFloat(h >> 8 & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
        }
        return Color(nsColor: NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? c(escuro, b) : c(claro, a) })
    }
    static let painel = par(0xFFFFFF, 0.84, escuro: 0x1E1E1E, 0.84)
    static let borda = par(0, 0.12, escuro: 0xFFFFFF, 0.16)
    static let poco = par(0, 0.06, escuro: 0, 0.28)
    static let texto = par(0, 0.85, escuro: 0xFFFFFF, 0.88)
    static let texto2 = par(0, 0.60, escuro: 0xFFFFFF, 0.62)
    static let linha = par(0, 0.10, escuro: 0xFFFFFF, 0.12)
    static let controle = par(0, 0.07, escuro: 0xFFFFFF, 0.11)
    static let grupo = par(0, 0.04, escuro: 0xFFFFFF, 0.06)
    static let limpar = par(0xFFCC00, escuro: 0xFFD600)
    static let sobreLimpar = Color.black.opacity(0.85)
    static let pesado = par(0x2C2C2E, escuro: 0x58585C)
    static let medio = par(0x3D3D40, escuro: 0x4A4A4E)
    static let leve = par(0x505054, escuro: 0x3E3E42)
    static let outros = par(0x66666B, escuro: 0x38383B)
    static let sobreBloco2 = par(0xFFFFFF, 0.82, escuro: 0xFFFFFF, 0.74)
    static let alerta = par(0xC9151B, escuro: 0xFF7A78)
    static let chave = par(0, 0.85, escuro: 0xFFFFFF, 0.86)
    static let chaveBotao = par(0xFFFFFF, escuro: 0x1E1E1E)
    static let chaveDesligada = par(0, 0.14, escuro: 0xFFFFFF, 0.20)
}

enum Painel {
    static let largura: CGFloat = 340, altura: CGFloat = 352, alturaAjustes: CGFloat = 272
    static let recuo: CGFloat = 14, canto: CGFloat = 28
    /// Texto solto do topo e do rodapé alinha com o nome dos blocos, não com a borda do mapa.
    static let recuoTexto: CGFloat = 12
    static let mapa = CGSize(width: 312, height: 240)
}

// MARK: - Peças

/// O mesmo que @State. A partir do SDK 27 o @State é uma macro que só vem com o Xcode, e aqui
/// o app compila só com as Ferramentas de Linha de Comando.
@propertyWrapper
struct Local<V>: DynamicProperty {
    private var guardado: State<V>
    init(wrappedValue: V) { guardado = State(initialValue: wrappedValue) }
    var wrappedValue: V { get { guardado.wrappedValue } nonmutating set { guardado.wrappedValue = newValue } }
}

struct Capsula: ButtonStyle {
    var amarelo = false
    func makeBody(configuration c: Configuration) -> some View { Corpo(c: c, amarelo: amarelo) }

    struct Corpo: View {
        let c: ButtonStyleConfiguration; let amarelo: Bool
        @Local private var sobre = false
        @Environment(\.isEnabled) private var ativo
        var body: some View {
            c.label
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(amarelo ? Cor.sobreLimpar : Cor.texto)
                .lineLimit(1).fixedSize()
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(Capsule().fill(amarelo ? Cor.limpar : Cor.controle))
                .overlay(Capsule().fill(Color.primary.opacity(c.isPressed ? 0.12 : sobre && ativo ? 0.05 : 0)))
                .contentShape(Capsule())
                .opacity(ativo ? 1 : 0.4)
                .scaleEffect(c.isPressed && !Mola.reduzir ? 0.96 : 1)
                .onHover { sobre = $0 }
                .animation(Mola.cor, value: sobre)
                .animation(Mola.cor, value: ativo)
                .animation(Mola.toque, value: c.isPressed)
        }
    }
}

struct BotaoIcone: View {
    var simbolo: String, nome: String, lado: CGFloat = 28, corpo: CGFloat = 13
    var acao: () -> Void
    @Local private var sobre = false
    @Environment(\.isEnabled) private var ativo
    var body: some View {
        Button(action: acao) {
            Image(systemName: simbolo)
                .font(.system(size: corpo, weight: .medium))
                .foregroundStyle(Cor.texto)
                .frame(width: lado, height: lado)
                .background(Circle().fill(Color.primary.opacity(sobre && ativo ? 0.07 : 0)))
                .opacity(ativo ? 1 : 0.3)
                .contentShape(Circle())
        }
        .buttonStyle(Toque(escala: 0.86))
        .onHover { sobre = $0 }
        .animation(Mola.cor, value: sobre)
        .animation(Mola.cor, value: ativo)
        .help(nome)
        .accessibilityLabel(nome)
    }
}

/// A chave dos Ajustes: preta quando ligada, pra não brigar com o amarelo.
struct Chave: ToggleStyle {
    func makeBody(configuration c: Configuration) -> some View {
        Button { c.isOn.toggle() } label: { c.label }
            .buttonStyle(Linha(ligada: c.isOn))
            .accessibilityRepresentation { Toggle(isOn: c.$isOn) { c.label } }
    }

    /// Apertado, o botão da chave estica na direção pra onde vai.
    struct Linha: ButtonStyle {
        var ligada: Bool
        func makeBody(configuration c: Configuration) -> some View {
            HStack(spacing: 0) {
                c.label.font(.system(size: 13)).foregroundStyle(Cor.texto)
                Spacer(minLength: 8)
                Capsule().fill(ligada ? Cor.chave : Cor.chaveDesligada)
                    .frame(width: 36, height: 16)
                    .overlay(alignment: ligada ? .trailing : .leading) {
                        Capsule().fill(ligada ? Cor.chaveBotao : .white)
                            .frame(width: c.isPressed && !Mola.reduzir ? 24 : 21, height: 12).padding(2)
                    }
            }
            .frame(height: 40)
            .contentShape(Rectangle())
            .animation(Mola.toque, value: ligada)
            .animation(Mola.toque, value: c.isPressed)
        }
    }
}

/// Canto de 14 onde o bloco encosta na quina do mapa, 4 no resto.
func forma(_ r: CGRect, em t: CGSize = Painel.mapa) -> UnevenRoundedRectangle {
    let e = r.minX < 1, d = r.maxX > t.width - 1, c = r.minY < 1, b = r.maxY > t.height - 1
    return UnevenRoundedRectangle(topLeadingRadius: e && c ? 14 : 4, bottomLeadingRadius: e && b ? 14 : 4,
                                  bottomTrailingRadius: d && b ? 14 : 4, topTrailingRadius: d && c ? 14 : 4, style: .continuous)
}

struct Rotulo: View {
    var nome: String, valor: String, cor: Color, cor2: Color, abre = false
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(nome).font(.system(size: 11, weight: .medium)).foregroundStyle(cor).frame(height: 14).padding(.trailing, abre ? Mapa.seta : 0)
            Text(valor).font(.system(size: 11)).foregroundStyle(cor2).frame(height: 14)
        }
        .lineLimit(1)
        .padding(.top, 8).padding(.horizontal, 12)
    }
}

/// Um bloco clicável do mapa.
struct Bloco<Extra: View>: View {
    var r: CGRect, fundo: Color, clicavel: Bool, ajuda: String
    var rotulo: Rotulo
    var acao: () -> Void
    @ViewBuilder var extra: (Bool) -> Extra
    @Local private var sobre = false

    var body: some View {
        Button(action: acao) {
            ZStack(alignment: .topLeading) {
                forma(r).fill(fundo)
                forma(r).fill(.white.opacity(sobre && clicavel ? 0.14 : 0))
                rotulo
                extra(sobre && clicavel)
            }
            .frame(width: r.width, height: r.height)
            .contentShape(Rectangle())
            .animation(Mola.cor, value: fundo)
        }
        .buttonStyle(Toque(escala: clicavel ? 1 - 4 / max(r.width, r.height, 80) : 1))   // 2 pt de cada lado, em qualquer tamanho
        .onHover { sobre = $0 }
        .animation(Mola.cor, value: sobre)
        .help(ajuda)
        .offset(x: r.minX, y: r.minY)
    }
}

// MARK: - Mapas

struct MapaDoDisco: View {
    var fatias: [Fatia]
    var abrir: (Fatia, CGRect) -> Void

    var body: some View {
        let r = Mapa.dispor(fatias.map { Mapa.peca(nome: $0.nome, valor: tamanho($0.kb), kb: $0.kb, abre: $0.abre) },
                            em: Painel.mapa, ultimaSozinha: fatias.last?.tipo == .outros)
        ZStack(alignment: .topLeading) {
            ForEach(Array(zip(fatias, r).enumerated()), id: \.element.0.id) { i, par in
                let (f, q) = par
                let clica = f.abre
                Bloco(r: q, fundo: Self.tom(f, em: fatias), clicavel: clica, ajuda: f.cam.isEmpty || f.tipo == .sistema ? "" : f.cam.replacingOccurrences(of: CLI.casa, with: "~"),
                      rotulo: Rotulo(nome: f.nome, valor: tamanho(f.kb), cor: .white, cor2: Cor.sobreBloco2, abre: clica),
                      acao: { if clica { abrir(f, q) } }) { sobre in
                    if clica {
                        Image(systemName: f.tipo == .pasta ? "chevron.right" : "arrow.up.forward")
                            .font(.system(size: 9, weight: .semibold)).foregroundStyle(.white)
                            .frame(width: q.width - 12, height: 14, alignment: .trailing)
                            .offset(x: sobre || Mola.reduzir ? 0 : -4, y: 8)
                            .opacity(sobre ? 1 : 0)
                    }
                }
                .transition(.surgir(i, q))
            }
        }
        .animation(Mola.tela, value: fatias)
        .frame(width: Painel.mapa.width, height: Painel.mapa.height, alignment: .topLeading)
    }

    /// Mais escuro (no tema claro) = pesa mais.
    static func tom(_ f: Fatia, em fatias: [Fatia]) -> Color {
        if f.tipo == .outros { return Cor.outros }
        let p = Double(f.kb) / Double(max(fatias.filter { $0.tipo != .outros }.map(\.kb).max() ?? 1, 1))
        return p >= 0.6 ? Cor.pesado : p >= 0.35 ? Cor.medio : Cor.leve
    }
}

struct MapaDaLimpeza: View {
    @EnvironmentObject var e: Estado
    var grupos: [Grupo]

    var body: some View {
        let r = Mapa.dispor(grupos.map { Mapa.peca(nome: $0.nome, valor: valor($0), kb: $0.kb, marca: $0.aberto == nil) },
                            em: Painel.mapa, ultimaSozinha: false)
        ZStack(alignment: .topLeading) {
            ForEach(Array(zip(grupos, r)), id: \.0.id) { g, q in
                let sim = e.marcados.contains(g.id) && g.aberto == nil
                if e.limpando && sim {   // o buraco que o bloco deixa
                    forma(q).fill(Cor.poco).opacity(0.6)
                        .frame(width: q.width, height: q.height).offset(x: q.minX, y: q.minY)
                        .transition(.identity)
                }
                if !e.apagado(g) {
                    Bloco(r: q, fundo: sim ? Cor.limpar : Cor.controle, clicavel: g.aberto == nil && !e.limpando, ajuda: g.ajuda,
                          rotulo: Rotulo(nome: g.nome, valor: valor(g),
                                         cor: sim ? Cor.sobreLimpar : g.aberto == nil ? Cor.texto : Cor.texto2,
                                         cor2: sim ? Cor.sobreLimpar : Cor.texto2),
                          acao: { e.alternar(g) }) { _ in
                        if g.aberto == nil { marca(sim, q, limpando: e.limpando && g.itens.contains { $0.id == e.agora }) }
                    }
                    .accessibilityAddTraits(sim ? .isSelected : [])
                    .animation(Mola.cor, value: sim)
                    .transition(.sumir(q))
                }
            }
        }
        .frame(width: Painel.mapa.width, height: Painel.mapa.height, alignment: .topLeading)
    }

    func valor(_ g: Grupo) -> String { g.aberto == nil ? tamanho(g.kb) : "Aberto" }

    func marca(_ sim: Bool, _ q: CGRect, limpando: Bool) -> some View {
        ZStack {
            Image(systemName: "circle").foregroundStyle(Cor.texto2).opacity(sim ? 0 : 1)
            Image(systemName: "checkmark.circle.fill").foregroundStyle(Cor.sobreLimpar)
                .scaleEffect(sim || Mola.reduzir ? 1 : 0.5).opacity(sim && !limpando ? 1 : 0)
            if limpando {
                ProgressView().controlSize(.small).scaleEffect(0.8).environment(\.colorScheme, .light).transition(.troca)
            }
        }
        .font(.system(size: 13))
        .frame(width: 15, height: 15)
        .animation(Mola.marca, value: sim)
        .animation(Mola.cor, value: limpando)
        .offset(x: q.width - 27, y: q.height < Mapa.baixo ? (q.height - 15) / 2 : q.height - 27)
    }
}

// MARK: - Painel

struct PainelView: View {
    @EnvironmentObject var e: Estado
    @Environment(\.displayScale) private var escala

    /// Três faixas (topo, mapa e rodapé) presas ao alto. Em cada uma, a tela que sai e a que entra se sobrepõem;
    /// quando a altura muda, só a borda da janela anda.
    var body: some View {
        ZStack(alignment: .top) {
            ZStack { topoAtual }.frame(height: 28).padding(.top, Painel.recuo)
            ZStack(alignment: .top) { meioAtual }.padding(.top, Painel.recuo * 2 + 28)
            ZStack(alignment: .top) { rodapeAtual }
        }
        .padding(.horizontal, Painel.recuo)
        .frame(width: Painel.largura).frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
        .animation(Mola.tela, value: e.tela)
        .animation(Mola.tela, value: e.pilha.count)
        .animation(Mola.tela, value: e.limpando)
        .animation(Mola.tela, value: e.medindo == nil)
        .animation(Mola.tela, value: e.acesso)
        .environment(\.locale, Locale(identifier: "pt_BR"))
    }

    @ViewBuilder var topoAtual: some View {
        switch e.tela {
        case .disco:
            if let a = e.pilha.last {
                topo(a.pasta.nome, voltar: true) { Text(tamanho(a.pasta.kb)) }.id(a.pasta.id).transition(.deslizar(10))
            } else {
                topoDoDisco.transition(.deslizar(-10))
            }
        case .limpeza:
            if e.limpando {
                topo("Limpando", voltar: false) {
                    Text("\(e.jaLimpo == 0 ? "0" : tamanho(e.jaLimpo, so: e.totalMarcado >= 976_000)) de \(tamanho(e.totalMarcado))")
                        .monospacedDigit().rola(Double(e.jaLimpo))
                }.transition(.troca)
            } else {
                topo("Limpeza", voltar: true) { EmptyView() }.transition(.deslizar(10))
            }
        case .ajustes: topo("Ajustes", voltar: true, rente: true) { botaoAtualizar }.transition(.deslizar(10))
        }
    }

    @ViewBuilder var meioAtual: some View {
        switch e.tela {
        case .disco: if e.acesso { disco.transition(.troca) } else { semAcesso.transition(.troca) }
        case .limpeza: MapaDaLimpeza(grupos: e.grupos ?? []).transition(.troca)
        case .ajustes: ajustes.transition(.troca)
        }
    }

    @ViewBuilder var rodapeAtual: some View {
        switch e.tela {
        case .disco: if let a = e.pilha.last { rodapeDaPasta(a).transition(.troca) } else { rodapeDoDisco.transition(.troca) }
        case .limpeza: rodapeDaLimpeza.transition(.troca)
        case .ajustes: rodapeDosAjustes.transition(.troca)
        }
    }

    // ── peças comuns ──

    func topo<D: View>(_ titulo: String, voltar: Bool, rente: Bool = false, @ViewBuilder detalhe: () -> D) -> some View {
        HStack(spacing: 10) {
            if voltar {
                BotaoIcone(simbolo: "chevron.left", nome: "Voltar") { e.voltar() }
                    .background(Circle().fill(Cor.controle))
                    .keyboardShortcut(.leftArrow, modifiers: .command)
            }
            Text(titulo).font(.system(size: 15, weight: .semibold)).foregroundStyle(Cor.texto).lineLimit(1)
            Spacer(minLength: 8)
            detalhe().font(.system(size: 13)).foregroundStyle(Cor.texto2).lineLimit(1).fixedSize()
        }
        .padding(.leading, voltar ? 0 : Painel.recuoTexto).padding(.trailing, rente ? 0 : Painel.recuoTexto)
        .frame(height: 28)
    }

    var topoDoDisco: some View {
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            if let l = e.leve {
                Text(tamanho(l.livre, so: true)).font(.system(size: 30, weight: .semibold)).kerning(-0.6)
                    .foregroundStyle(l.nivel == .critico ? Cor.alerta : Cor.texto)
                    .rola(Double(l.livre))
                Text("GB livres").font(.system(size: 13, weight: .medium)).foregroundStyle(Cor.texto2)
                Spacer(minLength: 8)
                ZStack(alignment: .trailing) {
                    Text(e.ganho.map { "+" + tamanho($0) } ?? (l.abaixo ? "Meta \(l.metaGb) GB" : "de \(tamanho(l.total, casas: 0))"))
                        .font(.system(size: 13)).foregroundStyle(Cor.texto2).id(e.ganho).transition(.troca)
                }
                .animation(Mola.tela, value: e.ganho)
            } else {
                Spacer()
            }
        }
        .padding(.horizontal, Painel.recuoTexto)
        .frame(height: 28)
        .accessibilityElement(children: .combine)
    }

    func rodape<A: View, B: View>(altura: CGFloat = Painel.altura, @ViewBuilder _ a: () -> A, @ViewBuilder _ b: () -> B) -> some View {
        HStack(spacing: 8) { a(); Spacer(minLength: 0); b() }.frame(height: 28)
            .padding(.top, altura - Painel.recuo - 28)
    }

    var botaoAjustes: some View {
        BotaoIcone(simbolo: "gearshape", nome: e.novaVersao == nil ? "Ajustes" : "Ajustes: versão nova") { e.tela = .ajustes }
            .overlay(alignment: .topTrailing) {
                if e.novaVersao != nil {
                    Circle().fill(Cor.texto).frame(width: 6, height: 6).padding(4).allowsHitTesting(false).transition(.troca)
                }
            }
            .animation(Mola.marca, value: e.novaVersao)
    }

    /// Só aparece quando há versão nova.
    var botaoAtualizar: some View {
        ZStack(alignment: .trailing) {
            if let v = e.novaVersao {
                Button { e.atualizarApp() } label: {
                    Text(e.atualizacao == .baixando ? "Atualizando…" : e.atualizacao == .falhou ? "Tentar de novo" : "Atualizar para \(v)")
                        .id(e.atualizacao).transition(.troca)
                }
                .buttonStyle(Capsula()).disabled(e.atualizacao == .baixando).transition(.troca)
            }
        }
        .animation(Mola.tela, value: e.novaVersao)
        .animation(Mola.tela, value: e.atualizacao)
    }

    func area<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Cor.poco)
            c()
        }
        .frame(width: Painel.mapa.width, height: Painel.mapa.height)
    }

    // ── disco ──

    /// O mapa e as pastas abertas ficam empilhados: cada pasta cresce do bloco clicado, por cima do mapa de onde veio.
    var disco: some View {
        ZStack(alignment: .topLeading) {
            raiz.opacity(e.pilha.isEmpty ? 1 : 0).animation(e.pilha.isEmpty ? Mola.tela : Mola.sai, value: e.pilha.isEmpty)
                .allowsHitTesting(e.pilha.isEmpty).accessibilityHidden(!e.pilha.isEmpty)
            ForEach(Array(e.pilha.enumerated()), id: \.offset) { i, a in
                let naFrente = i == e.pilha.count - 1
                ZStack(alignment: .topLeading) {
                    if a.dentro == nil {
                        Rectangle().fill(MapaDoDisco.tom(a.pasta, em: i == 0 ? e.fatias : e.pilha[i - 1].dentro ?? [])).transition(.opacity)
                    }
                    MapaDoDisco(fatias: a.dentro ?? []) { e.abrir($0, de: $1) }
                }
                .animation(Mola.tela, value: a.dentro == nil)
                .opacity(naFrente ? 1 : 0).allowsHitTesting(naFrente).accessibilityHidden(!naFrente)
                .zIndex(Double(i + 1))
                .transition(.abrir(de: a.de))
            }
        }
        .frame(width: Painel.mapa.width, height: Painel.mapa.height)
    }

    var raiz: some View {
        ZStack(alignment: .topLeading) {
            if let p = e.medindo { medindo(p).transition(.troca) } else if e.fatias.isEmpty { area { EmptyView() }.transition(.troca) }
            MapaDoDisco(fatias: e.medindo == nil ? e.fatias : []) { e.abrir($0, de: $1) }
        }
    }

    func medindo(_ p: Double) -> some View {
        area {
            let r = CGRect(x: 0, y: 0, width: max(80, (Painel.mapa.width * p).rounded()), height: Painel.mapa.height)
            ZStack(alignment: .topLeading) {
                forma(r).fill(Cor.pesado)
                Rotulo(nome: "Medindo", valor: "\(Int(p * 100))%", cor: .white, cor2: Cor.sobreBloco2)
                    .transaction { $0.animation = nil }.contentTransition(.identity)
            }
            .frame(width: r.width, height: r.height)
            .animation(Mola.tela, value: p)
        }
    }

    var semAcesso: some View {
        area {
            VStack(spacing: 10) {
                Image(systemName: "lock.fill").font(.system(size: 20)).foregroundStyle(Cor.texto2)
                Text("Sem acesso ao disco").font(.system(size: 13, weight: .medium)).foregroundStyle(Cor.texto)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    var rodapeDoDisco: some View {
        let inteiro = e.acesso && e.medindo == nil
        return rodape {
            HStack(spacing: 4) {
                botaoAjustes
                if inteiro {
                    BotaoIcone(simbolo: "arrow.clockwise", nome: "Medir de novo") { Task { await e.medirDeNovo() } }.transition(.troca)
                }
            }
            .padding(.horizontal, inteiro ? 5 : 0)
            .background(Capsule().fill(Cor.controle))
        } _: {
            ZStack(alignment: .trailing) {
                if !e.acesso {
                    Button("Dar acesso") { e.darAcesso() }.buttonStyle(Capsula()).transition(.troca)
                } else if e.medindo != nil {
                    Button("Parar") { e.parar() }.buttonStyle(Capsula()).transition(.troca)
                } else {
                    acaoDoDisco.transition(.troca)
                }
            }
            .animation(Mola.tela, value: e.grupos == nil)
        }
    }

    @ViewBuilder var acaoDoDisco: some View {
        if e.limpando {
            EmptyView()
        } else if e.naLixeira > 0 {
            Button("\(tamanho(e.naLixeira)) na Lixeira") {
                NSWorkspace.shared.open(URL(fileURLWithPath: CLI.casa + "/.Trash"))
            }.buttonStyle(Capsula())
        } else if e.totalMarcado > 0 {
            Button { e.irLimpar() } label: { Text("Limpar \(tamanho(e.totalMarcado))…").rola(Double(e.totalMarcado)) }
                .buttonStyle(Capsula(amarelo: true))
        } else if e.grupos?.contains(where: { $0.aberto == nil }) == true {
            Button("Revisar…") { e.irLimpar() }.buttonStyle(Capsula())
        } else {
            // nada a liberar, ou ainda procurando: o botão guarda o lugar, apagado
            Button("Limpar") {}.buttonStyle(Capsula()).disabled(true)
                .help(e.grupos == nil ? "Procurando o que limpar…"
                      : e.grupos?.first?.aberto.map { "Feche o \($0) para limpar" } ?? "Nada a limpar")
        }
    }

    func rodapeDaPasta(_ a: Estado.Aberta) -> some View {
        rodape { EmptyView() } _: {
            Button("Abrir no Finder") { NSWorkspace.shared.open(URL(fileURLWithPath: a.pasta.cam)) }.buttonStyle(Capsula())
        }
    }

    // ── limpeza ──

    var rodapeDaLimpeza: some View {
        rodape {
            if !e.limpando {
                Text("Ficam \(tamanho(e.livreDepois)) livres").font(.system(size: 13)).foregroundStyle(Cor.texto2)
                    .rola(Double(e.livreDepois)).padding(.leading, Painel.recuoTexto).transition(.troca)
            }
        } _: {
            ZStack(alignment: .trailing) {
                if e.limpando {
                    Button(e.parando ? "Parando…" : "Parar") { e.parar() }.buttonStyle(Capsula()).disabled(e.parando).transition(.troca)
                } else {
                    Button { Task { await e.limpar() } } label: { Text("Limpar \(tamanho(e.totalMarcado))").rola(Double(e.totalMarcado)) }
                        .buttonStyle(Capsula(amarelo: true)).disabled(e.totalMarcado == 0)
                        .opacity(e.armado ? 1 : 0.45).animation(Mola.cor, value: e.armado)
                        .transition(.troca)
                }
            }
        }
    }

    // ── ajustes ──

    var ajustes: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Meta de espaço livre").font(.system(size: 13)).foregroundStyle(Cor.texto)
                Spacer()
                HStack(spacing: 0) {
                    let gb = e.leve?.metaGb ?? 0
                    BotaoIcone(simbolo: "minus", nome: "Menos", lado: 24, corpo: 11) { e.mudarMeta(-1) }.repete().disabled(gb <= 5)
                    Text("\(gb) GB").font(.system(size: 13, weight: .medium)).monospacedDigit().foregroundStyle(Cor.texto).rola(Double(gb))
                    BotaoIcone(simbolo: "plus", nome: "Mais", lado: 24, corpo: 11) { e.mudarMeta(1) }.repete().disabled(gb >= 500)
                }
                .background(Capsule().fill(Cor.controle))
            }
            .frame(height: 40)
            Toggle("Avisar abaixo da meta", isOn: Binding(get: { e.leve?.vigilancia ?? false }, set: { e.avisar($0) }))
            Toggle("Limpar abaixo da meta", isOn: Binding(get: { e.leve?.autoLimpeza ?? false }, set: { e.limparSozinho($0) }))
                .disabled(e.leve?.vigilancia == false).opacity(e.leve?.vigilancia == false ? 0.4 : 1)
                .animation(Mola.cor, value: e.leve?.vigilancia)
            Toggle("Abrir com o Mac", isOn: Binding(get: { e.iniciaComMac }, set: { e.iniciarComMac($0) }))
        }
        .toggleStyle(Chave())
        .overlay(alignment: .top) { divisores }
        .padding(.horizontal, 12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Cor.grupo))
    }

    var rodapeDosAjustes: some View {
        rodape(altura: Painel.alturaAjustes) {
            Button("Histórico") { e.historico() }.buttonStyle(Capsula())
            Button("Sobre") { e.sobre() }.buttonStyle(Capsula())
        } _: {
            Button("Sair") { NSApp.terminate(nil) }.buttonStyle(Capsula())
        }
    }

    /// Uma linha de um pixel entre as linhas de 40, sem ocupar altura (meio ponto some em monitor 1x).
    var divisores: some View {
        VStack(spacing: 39) {
            Color.clear.frame(height: 0)
            ForEach(0..<3) { _ in Rectangle().fill(Cor.linha).frame(height: 1).scaleEffect(y: 1 / max(escala, 1), anchor: .top) }
        }
    }
}
