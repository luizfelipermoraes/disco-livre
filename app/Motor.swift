// A ponte entre o app e a ferramenta `diskgrid` (zsh): roda comandos, lê o JSON e guarda o estado das telas.
import AppKit
import ServiceManagement
import SwiftUI

// MARK: - Ferramenta de linha de comando

enum CLI {
    static let casa = ProcessInfo.processInfo.environment["HOME"] ?? NSHomeDirectory()
    static let instalada = casa + "/.local/bin/diskgrid"
    static let log = casa + "/Library/Logs/diskgrid.log"
    /// Só pra testes: usa outra cópia da ferramenta e não instala nada.
    static let deTeste = ProcessInfo.processInfo.environment["DISKGRID_CLI"]
    static var caminho: String { deTeste ?? instalada }

    /// Um comando em andamento. `linha` recebe cada linha assim que sai; `parar` pede pra encerrar com segurança.
    final class Comando: @unchecked Sendable {
        private let p = Process()
        func parar() { if p.isRunning { p.terminate() } }

        func rodar(_ args: [String], com ferramenta: String = CLI.caminho, linha: (@Sendable (String) -> Void)? = nil) async -> String {
            await withCheckedContinuation { cont in
                DispatchQueue.global(qos: .userInitiated).async { [p] in
                    p.executableURL = URL(fileURLWithPath: "/bin/zsh")
                    p.arguments = [ferramenta] + args
                    let saida = Pipe()
                    p.standardOutput = saida
                    p.standardError = FileHandle.nullDevice
                    p.standardInput = FileHandle.nullDevice
                    do { try p.run() } catch { cont.resume(returning: ""); return }
                    var tudo = Data(), resto = Data()
                    while true {
                        let d = saida.fileHandleForReading.availableData
                        if d.isEmpty { break }
                        tudo.append(d)
                        guard let linha else { continue }
                        resto.append(d)
                        while let i = resto.firstIndex(of: 10) {
                            linha(String(decoding: resto[resto.startIndex..<i], as: UTF8.self))
                            resto.removeSubrange(resto.startIndex...i)
                        }
                    }
                    p.waitUntilExit()
                    cont.resume(returning: String(decoding: tudo, as: UTF8.self))
                }
            }
        }
    }

    @discardableResult
    static func rodar(_ args: [String]) async -> String { await Comando().rodar(args) }

    /// Decodifica a última linha da saída (as anteriores são progresso).
    static func ler<T: Decodable>(_ tipo: T.Type, _ saida: String) -> T? {
        guard let ultima = saida.split(separator: "\n").last else { return nil }
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return try? d.decode(tipo, from: Data(ultima.utf8))
    }
}

// MARK: - Autoinstalação (pra quem baixou o .dmg e nunca abriu o Terminal)

enum Instalador {
    static let casa = CLI.casa

    /// "VERSAO=\"1.3.0\"" → "1.3.0"
    static func versao(_ caminho: String) -> String? {
        guard let txt = try? String(contentsOfFile: caminho, encoding: .utf8) else { return nil }
        for linha in txt.split(separator: "\n").prefix(30) where linha.hasPrefix("VERSAO=") {
            return linha.dropFirst(7).trimmingCharacters(in: CharacterSet(charactersIn: "\""))
        }
        return nil
    }

    /// Instala ou atualiza a ferramenta que vem dentro do app. Na primeira vez,
    /// também liga a vigilância com a meta padrão (30 GB). Retorna true se instalou agora.
    @discardableResult
    static func garantir() async -> Bool {
        guard let embutida = Bundle.main.path(forResource: "diskgrid", ofType: nil) else { return false }
        // quem vem do Disco Livre 2.x (o nome antigo) continua com a meta e os avisos que escolheu
        let vigiava = await CLI.Comando().rodar(["migrar"], com: embutida).contains("vigia")
        let instalou = await instalar(embutida)
        if vigiava { await CLI.rodar(["ativar"]) }
        return instalou
    }

    /// A 2.2 se atualiza para dentro de "Disco Livre.app". Troca o nome da pasta e reabre o app por ela.
    @MainActor
    static func trocarNome() -> Bool {
        let fm = FileManager.default, atual = Bundle.main.bundleURL
        let nova = atual.deletingLastPathComponent().appendingPathComponent("DiskGrid.app")
        guard atual.lastPathComponent == "Disco Livre.app", !fm.fileExists(atPath: nova.path),
              (try? fm.moveItem(at: atual, to: nova)) != nil else { return false }
        guard ProcessInfo.processInfo.environment["DISKGRID_NAO_ABRIR"] == nil else { exit(0) }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        p.arguments = ["-c", "while kill -0 $1 2>/dev/null; do sleep 0.1; done; open \"$2\"", "diskgrid", String(getpid()), nova.path]
        guard (try? p.run()) != nil else { return false }
        exit(0)
    }

    private static func instalar(_ embutida: String) async -> Bool {
        let fm = FileManager.default
        let primeiraVez = !fm.fileExists(atPath: casa + "/.config/diskgrid/config")
        let atual = versao(CLI.instalada)
        if atual != nil && atual == versao(embutida) && !primeiraVez { return false }

        try? fm.createDirectory(atPath: casa + "/.local/bin", withIntermediateDirectories: true)
        try? fm.removeItem(atPath: CLI.instalada)
        guard (try? fm.copyItem(atPath: embutida, toPath: CLI.instalada)) != nil else { return false }
        try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: CLI.instalada)
        // marca que veio pelo app: se o app sumir, o vigia se desinstala sozinho
        try? fm.createDirectory(atPath: casa + "/.config/diskgrid", withIntermediateDirectories: true)
        try? "1".write(toFile: casa + "/.config/diskgrid/via-app", atomically: true, encoding: .utf8)

        // skill pro Claude Code / Codex, se a pessoa usar
        if let skill = Bundle.main.path(forResource: "skill-diskgrid", ofType: nil) {
            for pasta in [".claude", ".codex"] where fm.fileExists(atPath: casa + "/" + pasta) {
                let destino = casa + "/" + pasta + "/skills/diskgrid"
                if (try? fm.destinationOfSymbolicLink(atPath: destino)) != nil { continue }   // atalho da pessoa: não troca
                try? fm.createDirectory(atPath: casa + "/" + pasta + "/skills", withIntermediateDirectories: true)
                try? fm.removeItem(atPath: destino)
                try? fm.copyItem(atPath: skill, toPath: destino)
            }
        }

        // comando diskgrid no Terminal
        let zshrc = casa + "/.zshrc"
        let atualZsh = [zshrc, casa + "/.zprofile"].compactMap { try? String(contentsOfFile: $0, encoding: .utf8) }.joined()
        if !atualZsh.contains(".local/bin") {
            let linha = "\n# diskgrid\nexport PATH=\"$HOME/.local/bin:$PATH\"\n"
            if let h = FileHandle(forWritingAtPath: zshrc) { h.seekToEndOfFile(); h.write(Data(linha.utf8)); h.closeFile() }
            else { try? linha.write(toFile: zshrc, atomically: true, encoding: .utf8) }
        }

        if primeiraVez {
            _ = await CLI.rodar(["config", "meta", "30"])
            _ = await CLI.rodar(["config", "auto-limpeza", "nao"])
            _ = await CLI.rodar(["ativar"])
        }
        return true
    }
}

// MARK: - Dados

struct Leve: Decodable {
    var livre: Int64; var total: Int64; var metaGb: Int
    var vigilancia: Bool; var autoLimpeza: Bool
    var nivel: Nivel {
        let livres = livre * 1024, meta = Int64(metaGb) * 1_000_000_000
        return livres >= meta ? .normal : livres * 2 >= meta ? .abaixo : .critico
    }
    var abaixo: Bool { nivel != .normal }
}

struct Medida: Decodable { var kb: Int64; var cam: String }
struct Medidas: Decodable { var idade: Int?; var itens: [Medida]? }

struct ItemLimpeza: Decodable, Identifiable {
    var id: String; var nivel: String; var kb: Int64; var quem: String
    var nome: String; var desc: String; var nota: String; var lixeira: Bool
}
struct Analise: Decodable { var itens: [ItemLimpeza] }
struct Versao: Decodable { var nova: String }
struct ResultadoLimpeza: Decodable { var liberadoKb: Int64; var lixeiraKb: Int64 }

/// Um bloco do mapa do disco.
struct Fatia: Identifiable, Equatable {
    enum Tipo { case pasta, arquivo, sistema, outros }
    var id: String { cam.isEmpty ? "outros" : cam }
    var abre: Bool { tipo == .pasta || tipo == .arquivo }   // tem a seta
    var nome: String; var kb: Int64; var cam: String; var tipo: Tipo
}

/// Um bloco da limpeza. Junta tudo que é do mesmo app (cache, relatórios, atualizações…).
struct Grupo: Identifiable {
    var id: String { nome + (seguro ? "+" : "-") }
    var nome: String; var seguro: Bool; var itens: [ItemLimpeza]
    var aberto: String?          // app que precisa fechar antes
    var kb: Int64 { itens.reduce(0) { $0 + $1.kb } }
    /// O que vai pra Lixeira continua ocupando espaço até ela ser esvaziada.
    var libera: Int64 { itens.filter { !$0.lixeira }.reduce(0) { $0 + $1.kb } }
    var ajuda: String {
        if let aberto { return "Feche o \(aberto)" }
        return itens.map { $0.desc + ($0.nota.isEmpty ? "" : ". " + $0.nota) }.joined(separator: "\n")
    }

    /// Junta por nome. Se parte do app está em uso, o bloco mostra só o que já dá pra limpar.
    static func juntar(_ itens: [ItemLimpeza], maximo: Int = 8) -> [Grupo] {
        var g: [Grupo] = []
        for (_, l) in Dictionary(grouping: itens, by: { $0.nome + $0.nivel }) {
            let livres = l.filter { $0.quem.isEmpty }
            g.append(Grupo(nome: l[0].nome, seguro: l[0].nivel == "seguro", itens: livres.isEmpty ? l : livres,
                           aberto: livres.isEmpty ? l[0].quem : nil))
        }
        g.sort { ($0.kb, $1.nome) > ($1.kb, $0.nome) }
        guard g.count > maximo else { return g }
        // os pequenos viram "Outros"; só junta o que é seguro e pode ser limpo agora
        var ficam = g, sobra: [ItemLimpeza] = []
        while ficam.count > maximo - 1, let i = ficam.lastIndex(where: { $0.seguro && $0.aberto == nil }) {
            sobra += ficam.remove(at: i).itens
        }
        ficam = Array(ficam.prefix(maximo - (sobra.isEmpty ? 0 : 1)))
        if !sobra.isEmpty { ficam.append(Grupo(nome: "Outros", seguro: true, itens: sobra)) }
        return ficam
    }
}

/// GB/MB decimais, igual ao Finder. Sem unidade quando `so` é true ("34,4").
func tamanho(_ kb: Int64, so: Bool = false, casas: Int = 1) -> String {
    let b = Double(max(kb, 0)) * 1024
    let gb = b >= 999_500_000 || so
    let n = String(format: "%.\(gb ? casas : 0)f", b / (gb ? 1e9 : 1e6)).replacingOccurrences(of: ".", with: ",")
    return so ? n : n + (gb ? " GB" : " MB")
}

// MARK: - Estado

@MainActor
final class Estado: ObservableObject {
    enum Tela: Equatable { case disco, limpeza, ajustes }
    /// `de`: onde o bloco estava no mapa anterior, pra tela crescer dali.
    struct Aberta: Equatable { var pasta: Fatia; var dentro: [Fatia]?; var de = CGRect(origin: .zero, size: Painel.mapa) }

    @Published var tela: Tela = .disco { didSet { trocouEm = Date(); aoMudar?() } }
    private var trocouEm = Date.distantPast
    @Published var leve: Leve? { didSet { aoMudar?() } }
    @Published var acesso = true
    @Published var medidas: [Medida]?
    @Published var medindo: Double?           // 0…1 enquanto a tela mostra a medição
    @Published var pilha: [Aberta] = []       // pastas abertas, uma dentro da outra
    @Published var grupos: [Grupo]?           // nil = ainda procurando
    @Published var marcados: Set<String> = []
    @Published var limpando = false
    @Published var parando = false            // "Parar" foi clicado: falta terminar o item atual
    @Published var agora: String?             // o item sendo limpo
    @Published var armado = true              // o "Limpar" da Limpeza já aceita clique
    @Published var feitos: Set<String> = []
    @Published var ganho: Int64?
    @Published var naLixeira: Int64 = 0
    @Published var iniciaComMac = SMAppService.mainApp.status == .enabled

    enum Atualizacao: Equatable { case parada, baixando, falhou }
    @Published var novaVersao: String?        // nil = já está em dia
    @Published var atualizacao: Atualizacao = .parada
    private var conferirDepoisDe = Date.distantPast

    var aoMudar: (() -> Void)?
    private var comando: CLI.Comando?
    private(set) var medindoAgora = false, analisando = false
    private var analisadoEm = Date.distantPast
    private var tarefaMeta: Task<Void, Never>?

    // ── leitura ──

    func atualizar() async {
        if let l = CLI.ler(Leve.self, await CLI.rodar(["dados", "leve"])) { leve = l }
    }

    /// O macOS só deixa ler estes lugares com Acesso Total ao Disco. Tentar também põe o app na lista dos Ajustes.
    /// Nem todos existem em toda versão do macOS (o do usuário sumiu no 27): o que não existe não conta como recusa.
    static func temAcesso() -> Bool {
        if CLI.deTeste != nil { return ProcessInfo.processInfo.environment["DISKGRID_SEM_ACESSO"] == nil }
        var recusado = false
        for cam in ["/Library/Application Support/com.apple.TCC/TCC.db",
                    CLI.casa + "/Library/Application Support/com.apple.TCC/TCC.db",
                    CLI.casa + "/Library/Safari", CLI.casa + "/Library/Messages"] {
            let f = open(cam, O_RDONLY)
            if f >= 0 { close(f); return true }
            if errno != ENOENT { recusado = true }
        }
        return !recusado
    }

    /// Ao abrir o painel: topo na hora, mapa guardado na hora, medições velhas em segundo plano.
    func preparar() async {
        acesso = Estado.temAcesso()
        await atualizar()
        guard acesso else { return }
        var velho = true
        if medidas == nil || !medindoAgora,
           let m = CLI.ler(Medidas.self, await CLI.rodar(["dados", "mapa", "--cache"])), let itens = m.itens {
            medidas = itens
            velho = (m.idade ?? .max) > 6 * 3600
        }
        async let a: Void = analisar()
        if velho { await medir(visivel: medidas == nil) }
        await a
    }

    func medir(visivel: Bool) async {
        if medindoAgora { if visivel { medindo = medindo ?? 0 }; return }
        medindoAgora = true
        if visivel { medindo = 0 }
        let c = CLI.Comando()
        comando = c
        let txt = await c.rodar(["dados", "mapa"]) { linha in
            let p = linha.split(separator: " ")
            guard p.count == 3, p[0] == "p", let n = Double(p[1]), let t = Double(p[2]), t > 0 else { return }
            Task { @MainActor in if self.medindo != nil { self.medindo = max(self.medindo ?? 0, n / t) } }
        }
        if let itens = CLI.ler(Medidas.self, txt)?.itens { medidas = itens }
        medindoAgora = false
        medindo = nil
        comando = nil
        await atualizar()
    }

    /// Botão ⟳: mede tudo de novo.
    func medirDeNovo() async {
        ganho = nil
        analisadoEm = .distantPast
        async let a: Void = analisar()
        await medir(visivel: true)
        await a
    }

    func analisar() async {
        guard !analisando, !limpando, Date().timeIntervalSince(analisadoEm) > 900 else { return }
        analisando = true
        defer { analisando = false }
        guard let a = CLI.ler(Analise.self, await CLI.rodar(["dados", "geral"])) else { return }
        // não troca a lista debaixo do dedo de quem já está escolhendo
        if grupos != nil && (tela == .limpeza || limpando) { return }
        analisadoEm = Date()
        let g = Grupo.juntar(a.itens)
        grupos = g
        marcados = Set(g.filter { $0.seguro && $0.aberto == nil }.map(\.id))
    }

    // ── mapa ──

    /// Os blocos da tela inicial: os 6 maiores e o resto em "Outros".
    var fatias: [Fatia] {
        guard let m = medidas, let l = leve else { return [] }
        return Estado.fatiar(m, total: l.total - l.livre)
    }

    static func fatiar(_ m: [Medida], total: Int64) -> [Fatia] {
        var f = m.filter { $0.kb * 100 >= total }.prefix(6).map { x -> Fatia in
            var dir: ObjCBool = false
            FileManager.default.fileExists(atPath: x.cam, isDirectory: &dir)
            let tipo: Fatia.Tipo = x.cam == "/System" ? .sistema
                : dir.boolValue && !NSWorkspace.shared.isFilePackage(atPath: x.cam) ? .pasta : .arquivo
            return Fatia(nome: nome(x.cam), kb: x.kb, cam: x.cam, tipo: tipo)
        }
        let resto = total - f.reduce(0) { $0 + $1.kb }
        if resto * 200 > total || f.isEmpty { f.append(Fatia(nome: "Outros", kb: max(resto, 0), cam: "", tipo: .outros)) }
        return f
    }

    /// Pastas do sistema com o nome que o Finder mostra em português.
    private static let padrao = ["/Applications": "Aplicativos"].merging(
        ["Applications": "Aplicativos", "Library": "Biblioteca", "Desktop": "Mesa", "Documents": "Documentos",
         "Downloads": "Downloads", "Movies": "Filmes", "Music": "Música", "Pictures": "Imagens", "Public": "Pública", ".Trash": "Lixeira"]
            .map { (CLI.casa + "/" + $0, $1) }) { a, _ in a }

    /// "/Applications/Adobe Photoshop 2027" → "Photoshop" · "~/.claude" → "Claude" · "~/Desktop" → "Mesa"
    static func nome(_ cam: String) -> String {
        if cam == "/System" { return "macOS" }
        if let n = padrao[cam] { return n }
        var n = FileManager.default.displayName(atPath: cam)
        if n.hasSuffix(".app") { n.removeLast(4) }
        if n.hasPrefix("."), n.count > 2 { n.removeFirst(); n = n.prefix(1).uppercased() + n.dropFirst() }
        if cam.hasPrefix("/Applications/") {
            if n == "Visual Studio Code" { return "VS Code" }
            for marca in ["Adobe ", "Microsoft ", "Google ", "Maxon "] where n.hasPrefix(marca) { n.removeFirst(marca.count) }
            n = n.replacingOccurrences(of: " 20[0-9]{2}$", with: "", options: .regularExpression)
        }
        return n
    }

    private var abriuEm = Date.distantPast

    func abrir(_ f: Fatia, de r: CGRect) {
        switch f.tipo {
        case .sistema, .outros: return
        case .arquivo: NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: f.cam)])
        case .pasta:
            // clique duplo, como no Finder, não pode entrar também na pasta de dentro
            guard Date().timeIntervalSince(abriuEm) > 0.35 else { return }
            abriuEm = Date()
            pilha.append(Aberta(pasta: f, dentro: nil, de: r))
            Task {
                let m = CLI.ler(Medidas.self, await CLI.rodar(["dados", "pasta", f.cam]))?.itens ?? []
                if let i = pilha.lastIndex(where: { $0.pasta == f }) { pilha[i].dentro = Estado.fatiar(m, total: f.kb) }
            }
        }
    }

    func voltar() {
        if tela != .disco { tela = .disco } else if !pilha.isEmpty { pilha.removeLast() }
    }

    // ── limpeza ──

    /// Os dois botões "Limpar" ficam no mesmo lugar: o segundo só acende depois que o clique duplo passou.
    func irLimpar() {
        guard !limpando else { return }
        armado = false
        tela = .limpeza
        Task { try? await Task.sleep(nanoseconds: 700_000_000); armado = true }
    }

    var escolhidos: [Grupo] { (grupos ?? []).filter { marcados.contains($0.id) && $0.aberto == nil } }
    var totalMarcado: Int64 { escolhidos.reduce(0) { $0 + $1.kb } }
    var livreDepois: Int64 { (leve?.livre ?? 0) + escolhidos.reduce(0) { $0 + $1.libera } }
    var jaLimpo: Int64 { escolhidos.flatMap(\.itens).filter { feitos.contains($0.id) }.reduce(0) { $0 + $1.kb } }
    func apagado(_ g: Grupo) -> Bool { limpando && marcados.contains(g.id) && g.itens.allSatisfy { feitos.contains($0.id) } }

    func alternar(_ g: Grupo) {
        guard g.aberto == nil, !limpando else { return }
        if marcados.contains(g.id) { marcados.remove(g.id) } else { marcados.insert(g.id) }
    }

    func limpar() async {
        let ids = escolhidos.flatMap(\.itens).map(\.id)
        // os dois botões "Limpar" ficam no mesmo lugar: um clique duplo no primeiro não pode apagar nada
        guard !ids.isEmpty, !limpando, Date().timeIntervalSince(trocouEm) > 0.7 else { return }
        feitos = []
        limpando = true
        let c = CLI.Comando()
        comando = c
        let txt = await c.rodar(["limpar-itens"] + ids + ["--json", "--progresso"]) { linha in
            let id = String(linha.dropFirst(2))
            if linha.hasPrefix("c ") { Task { @MainActor in self.agora = id } }
            if linha.hasPrefix("i ") { Task { @MainActor in withAnimation(Mola.tela) { _ = self.feitos.insert(id) } } }
        }
        let r = CLI.ler(ResultadoLimpeza.self, txt)
        comando = nil
        let depois = CLI.ler(Leve.self, await CLI.rodar(["dados", "leve"]))
        // a tela chega com o número de antes, e só então ele sobe.
        // `limpando` só desliga depois da troca: senão os blocos já limpos voltariam na tela que está saindo
        tela = .disco
        pilha = []
        try? await Task.sleep(nanoseconds: UInt64(350_000_000 * Mola.ritmo))
        naLixeira = r?.lixeiraKb ?? 0
        grupos = nil
        limpando = false
        parando = false
        agora = nil
        if let depois { leve = depois }
        ganho = r.map(\.liberadoKb)
        analisadoEm = .distantPast
        async let a: Void = analisar()
        await medir(visivel: false)
        await a
    }

    /// Limpeza: termina o item atual e para. Medição: descarta e mantém o mapa anterior.
    func parar() {
        comando?.parar()
        if limpando { parando = true }
    }

    /// Ao fechar o painel, a próxima abertura começa do início.
    func recolher() {
        guard !limpando else { return }
        tela = .disco
        pilha = []
        ganho = nil
        naLixeira = 0
    }

    // ── ajustes ──

    func mudarMeta(_ passo: Int) {
        guard let gb = leve?.metaGb else { return }
        let nova = min(500, max(5, passo > 0 ? (gb / 5 + 1) * 5 : (gb - 1) / 5 * 5))
        leve?.metaGb = nova
        tarefaMeta?.cancel()
        tarefaMeta = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            if !Task.isCancelled { await CLI.rodar(["config", "meta", "\(nova)"]) }
        }
    }

    func avisar(_ ligar: Bool) {
        leve?.vigilancia = ligar
        Task { await CLI.rodar([ligar ? "ativar" : "desativar"]); await atualizar() }
    }

    func limparSozinho(_ ligar: Bool) {
        leve?.autoLimpeza = ligar
        Task { await CLI.rodar(["config", "auto-limpeza", ligar ? "sim" : "nao"]) }
    }

    func iniciarComMac(_ ligar: Bool) {
        if ligar { try? SMAppService.mainApp.register() } else { try? SMAppService.mainApp.unregister() }
        iniciaComMac = SMAppService.mainApp.status == .enabled
    }

    /// Sem assinatura paga, o macOS prende a permissão à compilação exata: depois de instalar outra versão,
    /// a entrada antiga aparece ligada nos Ajustes mas não vale. Descarta a antiga uma vez por versão instalada.
    private static func esquecerAcessoAntigo() {
        guard CLI.deTeste == nil, let exe = Bundle.main.executablePath,
              let data = (try? FileManager.default.attributesOfItem(atPath: exe))?[.modificationDate] as? Date else { return }
        let marca = String(Int(data.timeIntervalSince1970))
        guard UserDefaults.standard.string(forKey: "acessoRefeito") != marca else { return }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        p.arguments = ["reset", "SystemPolicyAllFiles", "io.github.luizfelipermoraes.diskgrid"]
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return }
        p.waitUntilExit()
        if p.terminationStatus == 0 { UserDefaults.standard.set(marca, forKey: "acessoRefeito") }
    }

    func darAcesso() {
        if !Estado.temAcesso() {
            Estado.esquecerAcessoAntigo()
            _ = Estado.temAcesso()   // põe o app de volta na lista
        }
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!)
    }

    // ── versão nova ──

    /// Pergunta ao GitHub uma vez por dia. Sem resposta, tenta de novo em uma hora.
    func conferirVersao() async {
        guard Date() > conferirDepoisDe, atualizacao != .baixando else { return }
        conferirDepoisDe = Date().addingTimeInterval(3600)
        guard let v = CLI.ler(Versao.self, await CLI.rodar(["dados", "versao"])) else { return }
        conferirDepoisDe = Date().addingTimeInterval(24 * 3600)
        novaVersao = v.nova.isEmpty ? nil : v.nova
    }

    /// Baixa e troca o app. Dando certo, o instalador encerra este e abre o novo; só volta aqui se falhar.
    func atualizarApp() {
        guard atualizacao != .baixando else { return }
        atualizacao = .baixando
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/zsh")
        p.arguments = [CLI.caminho, "atualizar"]
        // sem Pipe: o instalador continua depois que este app fecha
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        p.standardInput = FileHandle.nullDevice
        p.terminationHandler = { p in
            let ok = p.terminationStatus == 0
            Task { @MainActor in
                self.atualizacao = ok ? .parada : .falhou
                if ok { self.novaVersao = nil }
            }
        }
        do { try p.run() } catch { atualizacao = .falhou }
    }

    func historico() {
        if !FileManager.default.fileExists(atPath: CLI.log) { FileManager.default.createFile(atPath: CLI.log, contents: nil) }
        NSWorkspace.shared.open(URL(fileURLWithPath: CLI.log))
    }

    func sobre() {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let a = NSAlert()
        a.messageText = "DiskGrid \(v)"
        a.informativeText = "Baseado no Disco Livre de Willian Carlos Lameu. Licença MIT."
        a.addButton(withTitle: "OK")
        a.addButton(withTitle: "Projeto original")
        a.addButton(withTitle: "Desinstalar…")
        NSApp.activate(ignoringOtherApps: true)
        switch a.runModal() {
        case .alertSecondButtonReturn: NSWorkspace.shared.open(URL(string: "https://github.com/Willclaf/disco-livre")!)
        case .alertThirdButtonReturn: desinstalar()
        default: break
        }
    }

    private func desinstalar() {
        let a = NSAlert()
        a.messageText = "Desinstalar o DiskGrid?"
        a.informativeText = "Remove o app, os avisos e as configurações."
        a.addButton(withTitle: "Desinstalar").hasDestructiveAction = true
        a.addButton(withTitle: "Cancelar")
        guard a.runModal() == .alertFirstButtonReturn else { return }
        Task {
            setenv("DISKGRID_DE_APP", "1", 1)
            await CLI.rodar(["desinstalar"])
            NSApp.terminate(nil)
        }
    }
}
