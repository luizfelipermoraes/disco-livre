// Divide um retângulo em colunas de blocos, com área proporcional ao tamanho.
// Bloco pequeno tem altura e largura mínimas pra caber o nome, então cresce um pouco além da proporção.
import AppKit

enum Mapa {
    static let vao: CGFloat = 3
    static let alturaMinima: CGFloat = 44
    /// Abaixo disso a marca de seleção vai pro lado do texto, no meio do bloco.
    static let baixo: CGFloat = 62
    /// Espaço à direita do nome pra seta que aparece ao passar o mouse.
    static let seta: CGFloat = 12

    struct Peca { var peso: Double; var largura: CGFloat; var larguraBaixo: CGFloat }

    static func larguraDoTexto(_ s: String, peso: NSFont.Weight) -> CGFloat {
        (s as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 11, weight: peso)]).width.rounded(.up)
    }

    static func peca(nome: String, valor: String, kb: Int64, marca: Bool = false, abre: Bool = false) -> Peca {
        let n = min(larguraDoTexto(nome, peso: .medium), 72) + (abre ? seta : 0), v = larguraDoTexto(valor, peso: .regular)
        return Peca(peso: Double(max(kb, 1)), largura: max(n, v) + 24, larguraBaixo: max(n, v) + 24 + (marca ? 21 : 0))
    }

    /// Reparte `total` conforme os pesos, sem ninguém abaixo do mínimo. nil se não couber.
    static func repartir(_ pesos: [Double], minimos: [CGFloat], total: CGFloat) -> [CGFloat]? {
        let livre = total - vao * CGFloat(pesos.count - 1)
        guard minimos.reduce(0, +) <= livre else { return nil }
        var fixo = Set<Int>()
        while true {
            let resto = livre - fixo.reduce(0) { $0 + minimos[$1] }
            let soma = pesos.indices.filter { !fixo.contains($0) }.reduce(0.0) { $0 + pesos[$1] }
            let t = pesos.indices.map { fixo.contains($0) ? minimos[$0] : resto * CGFloat(pesos[$0] / max(soma, 1e-9)) }
            guard let i = pesos.indices.first(where: { !fixo.contains($0) && t[$0] < minimos[$0] }) else { return arredondar(t, livre) }
            fixo.insert(i)
        }
    }

    /// Medidas em pontos inteiros, pra borda nunca cair no meio de um pixel.
    private static func arredondar(_ t: [CGFloat], _ livre: CGFloat) -> [CGFloat] {
        var r = t.map { $0.rounded() }
        r[r.indices.max { r[$0] < r[$1] }!] += livre - r.reduce(0, +)
        return r
    }

    /// `ultimaSozinha`: a última peça ("Outros") ocupa uma coluna só dela.
    static func dispor(_ pecas: [Peca], em tam: CGSize, ultimaSozinha: Bool) -> [CGRect] {
        guard !pecas.isEmpty else { return [] }
        let n = pecas.count - (ultimaSozinha && pecas.count > 1 ? 1 : 0)
        let total = pecas.reduce(0) { $0 + $1.peso }
        var melhor: (custo: Double, r: [CGRect])?
        for divisao in divisoes(n) {
            let colunas = divisao + (n < pecas.count ? [1] : [])
            guard let r = montar(pecas, colunas, tam) else { continue }
            var custo = 0.0
            for (i, q) in r.enumerated() {
                let ideal = pecas[i].peso / total, real = Double(q.width * q.height / (tam.width * tam.height))
                custo += abs(real - ideal) * 2.5                                            // fiel à proporção
                custo += (0.4 * ideal + 0.6 / Double(r.count)) * abs(log(Double(q.width / q.height) / 1.25)) * 0.5   // nem tira, nem poste
            }
            if melhor == nil || custo < melhor!.custo { melhor = (custo, r) }
        }
        return melhor?.r ?? []
    }

    private static func montar(_ p: [Peca], _ colunas: [Int], _ tam: CGSize) -> [CGRect]? {
        var i = 0, alturas: [[CGFloat]] = [], pesos: [Double] = [], minimos: [CGFloat] = []
        for q in colunas {
            let c = Array(p[i..<i + q]); i += q
            guard let h = repartir(c.map(\.peso), minimos: c.map { _ in alturaMinima }, total: tam.height) else { return nil }
            alturas.append(h)
            pesos.append(c.reduce(0) { $0 + $1.peso })
            minimos.append(zip(c, h).map { $1 < baixo ? $0.larguraBaixo : $0.largura }.max()!)
        }
        guard let larguras = repartir(pesos, minimos: minimos, total: tam.width) else { return nil }
        var r: [CGRect] = [], x: CGFloat = 0
        for (l, hs) in zip(larguras, alturas) {
            var y: CGFloat = 0
            for h in hs { r.append(CGRect(x: x, y: y, width: l, height: h)); y += h + vao }
            x += l + vao
        }
        return r
    }

    /// Todas as formas de cortar n peças seguidas em até 4 colunas de até 5.
    private static func divisoes(_ n: Int) -> [[Int]] {
        func corta(_ n: Int, _ k: Int) -> [[Int]] {
            if n == 0 { return [[]] }
            if k == 0 { return [] }
            return (1...min(n, 5)).flatMap { q in corta(n - q, k - 1).map { [q] + $0 } }
        }
        return corta(n, 4)
    }
}
