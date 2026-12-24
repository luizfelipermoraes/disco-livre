#!/bin/zsh
# Instala o diskgrid: ferramenta de terminal + app da barra de menus + skill pra IA + vigilância.
#
#   ./install.sh                         pergunta a meta e as opções, e no fim abre a análise geral
#   ./install.sh --sim                   instala com os padrões, sem perguntar (bom pra IA)
#   ./install.sh --meta 30 --vigia sim --auto-limpeza nao
#   Outras opções: --sem-app  --nao-abrir
set -e
cd "${0:A:h}"

B=$'\e[1m' D=$'\e[2m' G=$'\e[32m' Y=$'\e[33m' N=$'\e[0m'
[[ -t 1 ]] || B= D= G= Y= N=
BIN="$HOME/.local/bin"
VERSAO=$(sed -n 's/^VERSAO="\(.*\)"/\1/p' bin/diskgrid)

META= VIGIA= AUTO= SEM_APP= NAO_ABRIR= PERGUNTAR=1
[[ -t 0 ]] || PERGUNTAR=0
while (( $# )); do
  case $1 in
    --sim|-y)       PERGUNTAR=0 ;;
    --meta)         META=$2; shift ;;
    --vigia)        VIGIA=$2; shift ;;
    --auto-limpeza) AUTO=$2; shift ;;
    --sem-app)      SEM_APP=1 ;;
    --nao-abrir)    NAO_ABRIR=1 ;;
    -h|--help)      sed -n '2,7p' "$0"; exit 0 ;;
    *) print -r -- "opção desconhecida: $1" >&2; exit 1 ;;
  esac
  shift
done
# instalação por IA (sem perguntas): a própria IA conduz a análise geral e abre o app depois
(( PERGUNTAR )) || NAO_ABRIR=${NAO_ABRIR:-1}

print -r -- ""
print -r -- "${B}💽 Instalando o DiskGrid $VERSAO${N}"
[[ $(uname) == Darwin ]] || { print -r -- "O DiskGrid só funciona no macOS."; exit 1; }
MAC=$(sw_vers -productVersion)
(( ${MAC%%.*} >= 13 )) || { print -r -- "Precisa do macOS 13 (Ventura) ou mais novo. Este Mac está no $MAC."; exit 1; }

# 1. Ferramenta de terminal
mkdir -p "$BIN"
cp bin/diskgrid "$BIN/diskgrid"
chmod +x "$BIN/diskgrid"
print -r -- "${G}✓${N} Ferramenta em ~/.local/bin/diskgrid"

if [[ ":$PATH:" != *":$BIN:"* ]] && ! cat "$HOME/.zshrc" "$HOME/.zprofile" 2>/dev/null | grep -q '.local/bin'; then
  print -r -- '' >> "$HOME/.zshrc"
  print -r -- '# diskgrid' >> "$HOME/.zshrc"
  print -r -- 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.zshrc"
  print -r -- "${G}✓${N} Comando diskgrid liberado no Terminal (vale nas janelas novas)"
fi

# 2. Skill pro Claude Code / Codex
for dir in "$HOME/.claude" "$HOME/.codex"; do
  if [[ -d $dir ]]; then
    mkdir -p "$dir/skills"
    [[ -L "$dir/skills/diskgrid" ]] && continue   # atalho pra outra pasta: é da pessoa, não troca
    rm -rf "$dir/skills/diskgrid"
    cp -R skill/diskgrid "$dir/skills/diskgrid"
    print -r -- "${G}✓${N} Skill em ${dir/#$HOME/~}/skills/diskgrid"
  fi
done

# Quem vem do Disco Livre 2.x (o nome antigo) mantém as escolhas
VIGIAVA=$("$BIN/diskgrid" migrar)

# 3. Configuração (numa atualização, mantém o que a pessoa já tinha escolhido)
CONF_ATUAL="$HOME/.config/diskgrid/config"
ATUALIZANDO=
if [[ -f $CONF_ATUAL ]]; then
  ATUALIZANDO=1
  [[ -z $META ]] && META=$(sed -n 's/^META_GB=//p' "$CONF_ATUAL")
  [[ -z $AUTO ]] && AUTO=$(sed -n 's/^AUTO_LIMPEZA=//p' "$CONF_ATUAL")
  if [[ -z $VIGIA ]]; then
    [[ -f $HOME/Library/LaunchAgents/io.github.luizfelipermoraes.diskgrid.vigia.plist || -n $VIGIAVA ]] && VIGIA=sim || VIGIA=nao
  fi
fi
if (( PERGUNTAR )); then
  print -r -- ""
  [[ -z $META ]]  && { read -r "META?Quantos GB livres você quer manter no mínimo? [30] " || true; }
  [[ -z $VIGIA ]] && { read -r "VIGIA?Ligar a vigilância automática (avisa quando passar da meta)? [S/n] " || true; }
  if [[ $VIGIA != [nN]* && -z $AUTO ]]; then
    read -r "AUTO?Quando passar da meta, limpar o lixo seguro sozinho? [s/N] " || true
  fi
fi
[[ $META == <1-> ]] || META=30
[[ $VIGIA == [nN]* ]] && VIGIA=nao || VIGIA=sim
[[ $AUTO == [sSyY]* ]] && AUTO=sim || AUTO=nao

"$BIN/diskgrid" config meta "$META" >/dev/null
"$BIN/diskgrid" config auto-limpeza "$AUTO" >/dev/null
print -r -- "${G}✓${N} Meta: $META GB livres · limpeza automática: $AUTO"
if [[ $VIGIA == sim ]]; then
  "$BIN/diskgrid" ativar
elif [[ -f $HOME/Library/LaunchAgents/io.github.luizfelipermoraes.diskgrid.vigia.plist ]]; then
  "$BIN/diskgrid" desativar >/dev/null
fi

# 4. App da barra de menus
#    compilado aqui: precisa das Ferramentas de Linha de Comando da Apple (xcode-select --install)
APP_OK= DEST=
instalar_app() {   # $1 = pasta do .app
  DEST=/Applications
  [[ -w $DEST ]] || { DEST="$HOME/Applications"; mkdir -p "$DEST"; }
  pkill -x DiskGrid 2>/dev/null || true
  rm -rf "$DEST/DiskGrid.app"
  ditto "$1" "$DEST/DiskGrid.app"
  xattr -dr com.apple.quarantine "$DEST/DiskGrid.app" 2>/dev/null || true
  APP_OK=1
}

compilar_app() {
  command -v swiftc >/dev/null 2>&1 || return 1
  print -r -- "  Compilando o app (uns 30 segundos)…"
  app/build.sh >/dev/null 2>&1 || return 1
  instalar_app "app/build/DiskGrid.app"
}

if [[ -z $SEM_APP ]]; then
  compilar_app || true
  if [[ -n $APP_OK ]]; then
    print -r -- "${G}✓${N} App em ${DEST/#$HOME/~}/DiskGrid.app"
  else
    print -r -- "${Y}!${N} Não consegui instalar o app da barra de menus. A ferramenta de terminal funciona normalmente."
    print -r -- "  ${D}Pra tentar compilar: xcode-select --install e depois ./install.sh${N}"
  fi
fi

print -r -- ""
print -r -- "${G}${B}Pronto!${N} 🎉"

# 5. Primeira impressão: a análise geral do Mac
if [[ -z $NAO_ABRIR ]]; then
  if [[ -n $APP_OK ]]; then
    if [[ -n $ATUALIZANDO ]]; then
      open "$DEST/DiskGrid.app"
      print -r -- "Atualizado! O DiskGrid está de volta na barra de menus."
    else
      open "$DEST/DiskGrid.app"
      print -r -- ""
      print -r -- "👉 ${B}Olhe lá em cima, na barra de menus:${N} o DiskGrid abriu a análise geral do seu Mac."
      print -r -- "   Ele mostra quanto espaço escondido encontrou e você escolhe o que limpar."
    fi
  elif (( PERGUNTAR )); then
    "$BIN/diskgrid" geral
  fi
else
  print -r -- "  ${D}Próximo passo: diskgrid geral (análise geral do Mac)${N}"
fi
