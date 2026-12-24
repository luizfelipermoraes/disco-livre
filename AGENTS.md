# AGENTS.md — instruções para assistentes de IA

Você é um assistente de IA (Claude Code, Codex, Cursor etc.) e a pessoa pediu pra instalar ou usar o **diskgrid**. Siga este guia. A pessoa provavelmente **não é técnica**: fale em português simples e explique cada pedido de permissão antes de fazer.

## O que é

- `bin/diskgrid`: ferramenta de terminal (zsh puro, sem dependências) que analisa o disco, limpa lixo seguro e vigia o espaço livre.
- `app/`: app da barra de menus "DiskGrid" (SwiftUI). O instalador compila com `swiftc`.
- `skill/diskgrid/SKILL.md`: skill pro Claude Code / Codex usar a ferramenta.
- `instalar.sh`: baixa o `.dmg` da última versão e instala (também é o atualizador, dentro do app). `install.sh`: compila e instala a partir do código. `uninstall.sh`: remove.

Só funciona em **macOS 13 ou mais novo** (Intel ou Apple Silicon).

## Instalar (passo a passo)

O objetivo é que a pessoa termine **impressionada**: instalou e já viu quantos GB escondidos o Mac tinha. Não pule a análise geral (passo 4).

1. **Confirme que é um Mac com macOS 13+:** `sw_vers -productVersion`. Se não for Mac, avise que o DiskGrid é só pra macOS e pare.

2. **Pergunte à pessoa** (uma pergunta só, com os padrões sugeridos):
   - Quantos GB livres ela quer manter no mínimo (padrão **30**)
   - Se quer a vigilância automática (padrão **sim**)
   - Se quer que ele limpe o lixo seguro sozinho quando passar da meta (padrão **não**)

3. **Instale sem perguntas interativas.** Precisa das Ferramentas de Linha de Comando da Apple (`xcode-select --install`). Se a pessoa não tiver, use `./instalar.sh`, que baixa o app pronto, e depois ajuste com `diskgrid config`.
   ```bash
   ./install.sh --sim --meta 30 --vigia sim --auto-limpeza nao
   ```
   (troque os valores pelo que a pessoa escolheu.)

   O instalador:
   - copia a ferramenta pra `~/.local/bin/diskgrid` e libera o comando no `~/.zshrc`
   - copia a skill pra `~/.claude/skills/` e `~/.codex/skills/` (se essas pastas existirem)
   - salva a configuração e liga a vigilância (LaunchAgent `io.github.luizfelipermoraes.diskgrid.vigia`, a cada 3 h)
   - instala `/Applications/DiskGrid.app` (compilado aqui; se não der, segue só com o terminal)
   - com `--sim`, **não abre o app**: é você que conduz a análise geral

4. **Análise geral (a primeira impressão — obrigatória):**
   ```bash
   ~/.local/bin/diskgrid dados geral
   ```
   Devolve JSON: `{"livre": KB, "itens": [{"id","nivel","kb","quem","desc","nota","lixeira"}]}` (`kb` em KB; 1 GB ≈ 976 562 KB).
   - Mostre à pessoa uma **tabela** com o total encontrado em destaque ("Encontrei **26,4 GB** que dá pra liberar"), separada em:
     - **Seguro** (`nivel: "seguro"`) — se recria sozinho; sugira limpar todos.
     - **Revise** (`nivel: "revisar"`) — é da pessoa; explique a `nota` de cada um; só entra se ela pedir.
   - Itens com `quem` preenchido estão em uso: peça pra pessoa **fechar aquele app** (ex.: "feche o Google Chrome") e rode `dados geral` de novo depois.
   - Pergunte **quais limpar** e espere a resposta. Nunca limpe sem o "sim" dela.
   - Limpe só os escolhidos:
     ```bash
     ~/.local/bin/diskgrid limpar-itens <id> <id> ... --json
     ```
     Devolve `{"liberado_kb","lixeira_kb","itens","livre_antes","livre_depois","pulados":[{"desc","quem"}]}`.
   - Comemore com o número real: "🎉 Você liberou **X GB** que estavam escondidos. Antes: A livres → agora: B livres."
   - Se `lixeira_kb > 0`: explique que esses arquivos foram pra **Lixeira** (dá pra recuperar) e ainda ocupam espaço. Pergunte se pode esvaziar. Só com o "sim": `~/.local/bin/diskgrid esvaziar-lixeira --sim` (o macOS pode pedir permissão pra controlar o Finder: é pra esvaziar a Lixeira).
   - Se a pessoa não quiser limpar nada agora: `~/.local/bin/diskgrid geral --pular` (o app não pergunta de novo).

5. **Abra o app:** `open -a "DiskGrid"`. Diga que o ícone de disco com os GB livres está na **barra de menus** (lá em cima, à direita) e que um clique abre o mapa do disco. Na primeira vez ele pede Acesso Total ao Disco: clique em **Dar acesso**.

6. **Confira se deu certo:**
   ```bash
   ~/.local/bin/diskgrid                      # espaço livre, meta e "Vigilância: ligada"
   launchctl print gui/$(id -u)/io.github.luizfelipermoraes.diskgrid.vigia | grep "last exit"   # deve ser 0
   ```

## Permissões que podem aparecer

| Quando | O que a pessoa vê | O que dizer |
|---|---|---|
| Esvaziar a Lixeira | "… quer controlar o Finder" | "É só pra esvaziar a Lixeira, pode permitir" |
| Análise geral | Talvez "… quer acessar a pasta Downloads" | "É pra achar instaladores velhos (.dmg) esquecidos" |
| Primeira notificação | "Editor de Scripts quer enviar notificações" | "É o aviso de pouco espaço, pode permitir" |
| Depois de instalar outra versão | "Sem acesso ao disco", mesmo com o app ligado nos Ajustes | "A permissão vale só pra versão anterior. Clique em **Dar acesso**, ligue o DiskGrid na lista e aceite **Encerrar e Reabrir**" |
| Abrir o app | Baixado pelo navegador: "não foi possível verificar o desenvolvedor". Pelo Terminal ou compilado: nada | "O app não tem assinatura paga da Apple. Em Ajustes do Sistema › Privacidade e Segurança, clique em **Abrir Mesmo Assim**" |
| Medir pastas | Talvez "DiskGrid quer acessar dados de outros apps" | "É só pra medir o tamanho das pastas, não lê o conteúdo" |

## Usar depois de instalado

Leia `skill/diskgrid/SKILL.md`: tem o fluxo completo de análise e limpeza, as regras de segurança e casos reais.

Regras que valem sempre:
- **Nunca apague arquivos pessoais** sem um "sim" explícito pra aquele item. Prefira `diskgrid mover <pasta> <HD externo>` ou mandar pra Lixeira.
- `diskgrid limpar --executar --sim` só apaga lixo que se recria (cache, logs velhos, relatórios de crash).
- Pra parar tarefas em segundo plano, use `diskgrid pausar-tarefa <label>` (reversível). Não apague o `.plist`.

## Desinstalar

```bash
./uninstall.sh
```

Remove ferramenta, app, skill, configuração e vigilância. Não desfaz nada que já foi limpo.

## Desenvolver

- Ferramenta: `zsh -n bin/diskgrid` checa a sintaxe. `DISKGRID_DIR=/tmp/x bin/diskgrid ...` usa uma pasta de configuração separada pra testes.
- O app lê os dados em JSON: `dados leve` (topo e ajustes, na hora), `dados mapa [--cache]` (blocos; mostra o andamento em linhas `p feitos total`), `dados pasta <caminho>` (dentro de um bloco) e `dados geral` (o que dá pra limpar).
- Arquivos do app: `Motor.swift` (dados e estado), `Mapa.swift` (disposição dos blocos), `Telas.swift` (visual, conforme o Figma), `Movimento.swift` (molas e transições; tudo vira esmaecer com "Reduzir movimento"), `DiskGrid.swift` (barra de menus e painel), `Marca.swift` + `icone.swift` (ícone).
- `app/testes/fotos.sh <pasta>` fotografa todas as telas em claro e escuro. `app/testes/fotos.sh assets leiame` refaz as imagens do README (disco inventado; nunca use print de um Mac real). `app/testes/fluxo.sh <pasta>` usa o app de verdade, em simulação e com uma pasta pessoal falsa. Com `DISKGRID_QUADROS=1 DISKGRID_RITMO=8` ele fotografa as transições em câmera lenta (`DISKGRID_SEM_MOVIMENTO=1` simula o "Reduzir movimento").
- App: `app/build.sh` gera `app/build/DiskGrid.app` (universal, assinado ad-hoc).
- Página: `site/`, só arquivos, em https://diskgrid.flabs.workers.dev. Publicar com `npx wrangler deploy`, com `CLOUDFLARE_ACCOUNT_ID` no `.env`. O painel da página usa um disco inventado; se o app mudar de visual, mude nela também.
- Janela do `.dmg`: `app/janela.swift` desenha os blocos do fundo e o `app/dmg.sh` monta. Se mudar o tamanho da janela ou o lugar dos ícones, refaça `app/janela.dsstore` com `app/janela.py`.
- **Testes sem apagar nada:** `DISKGRID_SIMULAR=1` faz a ferramenta executar tudo, menos apagar (registra em `$DISKGRID_DIR/simulado.log`). Use sempre isso ao testar limpeza numa máquina real.
- **Nova versão:** suba `VERSAO` em `bin/diskgrid`, rode `app/dmg.sh` e `app/testes/instalacao.sh`, junte na `main` e publique:
  `gh release create vX.Y.Z app/build/{DiskGrid,DiscoLivre}.dmg{,.sha256} --repo luizfelipermoraes/diskgrid --title "DiskGrid X.Y.Z"`
  O `DiscoLivre.dmg` é o mesmo app, para quem ainda está na 2.2, do nome antigo. `diskgrid migrar` traz as escolhas dessa pessoa e não mexe no Disco Livre original, de outro autor.
  Quem já tem o app vê um ponto na engrenagem e atualiza pelos Ajustes. Só funciona com o repositório público (o app não usa senha nem token).
- `dados versao` devolve `{"nova":"X.Y.Z"}` (vazio = em dia). `DISKGRID_API` e `DISKGRID_DMG` trocam os endereços nos testes.
