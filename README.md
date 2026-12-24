<div align="center">

<img src="assets/icone.png" alt="Ícone do DiskGrid" width="128">

# DiskGrid

**O mapa do seu disco, na barra de menus do Mac.**<br>
Mostra o que ocupa espaço, limpa o que se recria sozinho e avisa antes de faltar.

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-3D3D40?style=flat-square)
![Swift](https://img.shields.io/badge/Swift-SwiftUI-3D3D40?style=flat-square)
[![Licença MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-FFCC00?style=flat-square)](LICENSE)

**[Ver a página e testar o painel](https://diskgrid.flabs.workers.dev)**

[Instalar](#instalar) · [Como funciona](#como-funciona) · [O que ele apaga](#o-que-ele-apaga) · [Terminal](#terminal) · [Sobre este fork](#sobre-este-fork)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/painel-escuro.png">
  <img src="assets/painel-claro.png" alt="À esquerda, o mapa do disco com 68,2 GB livres. À direita, a limpeza com 16,7 GB marcados em amarelo." width="764">
</picture>

</div>

> Este projeto é um fork do [Disco Livre](https://github.com/Willclaf/disco-livre), criado por Willian Carlos Lameu. O app foi redesenhado e reescrito; a ferramenta de terminal parte da original. [Veja o que mudou](#sobre-este-fork).

## Recursos

- **Mapa do disco.** Cada bloco tem o tamanho do que ocupa. Clique para ver o que há dentro.
- **Limpeza com escolha.** Você vê cada item antes, e só o que está em amarelo sai.
- **Meta de espaço livre.** Abaixo dela, o bloco do ícone na barra fica amarelo e você recebe um aviso. Abaixo da metade, ele fica vermelho.
- **Terminal completo.** A análise e a limpeza também funcionam pelo comando `diskgrid`.
- **Skill para IA.** O Claude Code e o Codex aprendem a analisar o Mac e a pedir permissão antes de limpar.
- **Tudo no seu Mac.** Sem conta e sem coleta de dados. O app só acessa a internet para ver, uma vez por dia, se há versão nova no GitHub, e para baixá-la quando você pede.

## Instalar

Precisa do macOS 13 ou mais novo, Intel ou Apple Silicon.

### Pelo .dmg

1. Baixe o **[DiskGrid.dmg](https://github.com/luizfelipermoraes/diskgrid/releases/latest/download/DiskGrid.dmg)**.
2. Abra o arquivo e arraste o **DiskGrid** para **Applications**.
3. Abra o app. Na primeira vez, o macOS avisa que não conseguiu verificar o desenvolvedor: vá em **Ajustes do Sistema › Privacidade e Segurança** e clique em **Abrir Mesmo Assim**.

### Pelo Terminal

```bash
zsh -c "$(curl -fsSL https://raw.githubusercontent.com/luizfelipermoraes/diskgrid/main/instalar.sh)"
```

Baixa o mesmo app, confere o arquivo e o abre na barra de menus, sem o aviso do macOS.

### Acesso ao disco

O macOS esconde o tamanho das pastas de outros apps até você liberar o **Acesso Total ao Disco**:

1. No painel, clique em **Dar acesso**.
2. Ligue o **DiskGrid** na lista.
3. Aceite **Encerrar e Reabrir**.

O app não tem assinatura paga da Apple, então o macOS pede esse acesso de novo a cada versão instalada.

### Atualizar

Quando sai uma versão nova, um ponto aparece na engrenagem do painel. Abra os **Ajustes** e clique em **Atualizar**. Pelo Terminal, use `diskgrid atualizar`.

Suas configurações são mantidas. O acesso ao disco precisa ser dado de novo.

Até a versão 2.2, este app se chamava Disco Livre. Quem já o tem atualiza do mesmo jeito: a meta, os avisos e o histórico continuam, e o app antigo vai para a Lixeira. Se ele abria com o Mac, ligue essa opção de novo nos **Ajustes**. O Disco Livre original, de Willian Carlos Lameu, não é alterado.

## Como funciona

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/telas-escuro.png">
  <img src="assets/telas-claro.png" alt="Três telas: uma pasta aberta no mapa, a limpeza em andamento e os ajustes.">
</picture>

| Tela | O que faz |
|---|---|
| **Mapa** | Mostra os maiores blocos do disco. Clique para entrar numa pasta e abri-la no Finder. O botão ⟳ mede tudo de novo. |
| **Limpeza** | Lista o que pode sair. Amarelo vai ser limpo; cinza fica. **Aberto** indica um app em uso: feche-o para limpar. |
| **Ajustes** | Define a meta, o aviso, a limpeza automática e a abertura com o Mac. |

Nada é apagado no primeiro clique em **Limpar…**: ele só abre a lista. A limpeza começa no segundo.

### Vigilância

A cada 3 horas, uma tarefa em segundo plano confere o disco e avisa quando:

- o espaço livre fica abaixo da meta;
- o disco perde mais de 10 GB em 24 horas;
- um app gera relatórios de erro sem parar. Nesse caso, ela já apaga os relatórios (para desligar: `diskgrid config limpar-crash nao`).

A limpeza automática vem **desligada**. Ligada, ela só apaga itens seguros quando o espaço fica abaixo da meta.

## O que ele apaga

| | Exemplos | Como sai |
|---|---|---|
| **Seguro**<br>já vem marcado | Caches de navegadores, Adobe Camera Raw, Spotify, Xcode, npm, pip e Homebrew; relatórios de erro; logs com mais de 7 dias; atualizações já baixadas | Apagado. Os apps recriam o que precisarem |
| **Revise**<br>só se você marcar | Instaladores antigos em Downloads, conversas antigas do Codex, modelos do Hugging Face | Vai para a Lixeira |
| **Revise**<br>só se você marcar | Navegadores do Playwright, suporte a iPhone do Xcode | Apagado. É baixado ou recriado quando for preciso |

- Itens de apps abertos são pulados.
- Fotos, projetos e perfis de navegador não entram na lista.
- A limpeza só mexe na sua pasta pessoal.
- O que saiu fica anotado em `~/Library/Logs/diskgrid.log`, ou em **Ajustes › Histórico**.

## Terminal

```bash
diskgrid                       # espaço livre, meta e vigilância
diskgrid geral                 # encontra o que dá para limpar e deixa você escolher
diskgrid analisar              # raio-x completo do disco
diskgrid limpar                # mostra o lixo seguro, sem apagar
diskgrid limpar --executar     # apaga o lixo seguro, com confirmação
diskgrid mover <pasta> <HD>    # leva uma pasta para o HD externo e deixa um atalho
```

O `mover` só apaga a pasta original depois de conferir o número de arquivos e o tamanho da cópia.

<details>
<summary><b>Configuração e tarefas em segundo plano</b></summary>

```bash
diskgrid config                       # ver tudo
diskgrid config meta 30               # espaço livre mínimo, em GB
diskgrid config auto-limpeza sim      # limpar sozinho abaixo da meta
diskgrid config intervalo 3           # conferir a cada 3 horas
diskgrid ativar                       # liga a vigilância
diskgrid desativar                    # desliga a vigilância

diskgrid pausar-tarefa <nome>         # para uma tarefa em segundo plano
diskgrid religar-tarefa <nome>        # desfaz
```

A lista completa está em `diskgrid ajuda`.

</details>

### Com o Claude Code ou o Codex

O instalador copia uma skill para os dois, se estiverem no Mac. Depois é só pedir:

> Meu Mac está sem espaço, me ajuda?

## Desinstalar

Em **Ajustes › Sobre › Desinstalar…** ou, na pasta do projeto:

```bash
./uninstall.sh
```

Arrastar o app para a Lixeira não basta, porque a vigilância continua ligada.

## Desenvolvimento

```
app/      app da barra de menus (SwiftUI, sem dependências)
bin/      ferramenta de terminal (zsh)
skill/    skill para o Claude Code e o Codex
site/     página na web (HTML, CSS e JavaScript)
```

Para compilar e instalar a partir do código, com as Ferramentas de Linha de Comando da Apple (`xcode-select --install`):

```bash
git clone https://github.com/luizfelipermoraes/diskgrid.git
cd diskgrid
./install.sh
```

```bash
app/build.sh                      # gera app/build/DiskGrid.app
app/dmg.sh                        # gera app/build/DiskGrid.dmg
app/testes/instalacao.sh          # testa instalar e atualizar pelo .dmg, em pastas falsas
app/testes/fluxo.sh <pasta>       # usa o app de verdade, em simulação
app/testes/fotos.sh <pasta>       # fotografa todas as telas, em claro e escuro
app/testes/fotos.sh assets leiame # refaz as imagens deste README
```

Para testar uma limpeza sem apagar nada, use `DISKGRID_SIMULAR=1`. Mais detalhes em [AGENTS.md](AGENTS.md).

## Sobre este fork

Partimos da versão 1.4.1 do [projeto original](https://github.com/Willclaf/disco-livre), de Willian Carlos Lameu. São dele a ideia, a ferramenta de terminal e a skill que servem de base aqui.

| | Original (1.4.1) | DiskGrid |
|---|---|---|
| **Painel** | Resumo com anel e lista de detalhes | Mapa do disco em blocos |
| **Limpeza** | Lista de itens | Blocos por app, no mesmo mapa |
| **Visual** | Verde, laranja e vermelho | Cinza, com amarelo no que vai ser limpo e vermelho quando o espaço está crítico |
| **Nome** | Disco Livre | DiskGrid, desde a versão 3.0 |
| **Ícone** | Disco em anel | Novo, no app e na barra de menus |

As versões seguem caminhos separados, e este fork não é mantido nem endossado pelo autor original. Se o app te ajudou, [apoie o trabalho dele](https://github.com/Willclaf/disco-livre#apoie).

## Licença

[MIT](LICENSE). Copyright © 2026 Willian Carlos Lameu, com as modificações deste fork sob a mesma licença.
