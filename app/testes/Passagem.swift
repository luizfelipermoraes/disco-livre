// Roda a autoinstalação do app fora dele, numa pasta pessoal falsa (usado por instalacao.sh).
@main
enum Passagem {
    static func main() async { print(await Instalador.garantir() ? "instalou" : "nada a fazer") }
}
