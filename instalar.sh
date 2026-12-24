#!/bin/zsh
# Baixa o app pronto e instala, sem git e sem ferramentas da Apple:
#   zsh -c "$(curl -fsSL https://raw.githubusercontent.com/luizfelipermoraes/disco-livre/main/instalar.sh)"
# O app traz uma cópia deste arquivo e o usa pra se atualizar (`disco-livre atualizar`).
# Ao abrir, o próprio app instala a ferramenta de terminal e a skill, e mantém as configurações.
#
# Só pra testes: DISCO_LIVRE_DMG (outro endereço), DISCO_LIVRE_DESTINO (outra pasta), DISCO_LIVRE_NAO_ABRIR=1

erro() { print -r -- "✗ $1" >&2; exit 1; }

# Tudo numa função: o zsh lê o arquivo inteiro antes de começar, e ele pode ser trocado no meio da atualização.
principal() {
  local url="${DISCO_LIVRE_DMG:-https://github.com/luizfelipermoraes/disco-livre/releases/latest/download/DiscoLivre.dmg}"
  local dest="$DISCO_LIVRE_DESTINO" nome="Disco Livre.app" v

  [[ $(uname) == Darwin ]] || erro "O Disco Livre só funciona no macOS."
  v=$(sw_vers -productVersion)
  (( ${v%%.*} >= 13 )) || erro "Precisa do macOS 13 (Ventura) ou mais novo. Este Mac está no $v."

  if [[ -z $dest ]]; then
    dest=/Applications
    [[ -d "$HOME/Applications/$nome" && ! -d "/Applications/$nome" || ! -w /Applications ]] && dest="$HOME/Applications"
  fi
  mkdir -p "$dest" || erro "Não consegui usar a pasta $dest."

  TMP=$(mktemp -d) || erro "Não consegui criar uma pasta temporária."
  NOVO="$dest/.$nome.novo"
  trap 'hdiutil detach -quiet "$TMP/disco" 2>/dev/null; rm -rf "$TMP" "$NOVO"' EXIT

  print -r -- "Baixando o Disco Livre…"
  curl -fsSL --retry 2 -o "$TMP/DiscoLivre.dmg" "$url" && curl -fsSL --retry 2 -o "$TMP/sha" "$url.sha256" ||
    erro "Não consegui baixar. Confira a internet e tente de novo."
  [[ $(shasum -a 256 "$TMP/DiscoLivre.dmg" | cut -d' ' -f1) == $(cut -d' ' -f1 "$TMP/sha") ]] ||
    erro "O arquivo baixado veio diferente do publicado. Nada foi instalado."

  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$TMP/disco" "$TMP/DiscoLivre.dmg" || erro "Não consegui abrir o .dmg."
  codesign --verify --deep --strict "$TMP/disco/$nome" 2>/dev/null || erro "O app baixado está danificado. Nada foi instalado."

  # copia ao lado e só então troca: se algo falhar no meio, o app atual continua lá
  rm -rf "$NOVO"
  ditto "$TMP/disco/$nome" "$NOVO" || erro "Não consegui copiar o app para $dest."
  pkill -f "^$dest/$nome/Contents/MacOS/DiscoLivre" 2>/dev/null
  if [[ -d "$dest/$nome" ]]; then
    mv "$dest/$nome" "$TMP/antigo.app" || erro "Não consegui trocar o app em $dest."
  fi
  if ! mv "$NOVO" "$dest/$nome"; then
    [[ -d "$TMP/antigo.app" ]] && mv "$TMP/antigo.app" "$dest/$nome"
    erro "Não consegui trocar o app em $dest."
  fi

  v=$(defaults read "$dest/$nome/Contents/Info" CFBundleShortVersionString)
  print -r -- "✓ Disco Livre $v em $dest"
  [[ -n $DISCO_LIVRE_NAO_ABRIR ]] && return 0
  open "$dest/$nome"
  print -r -- "  Ele está na barra de menus. Clique em Dar acesso para começar."
}

principal "$@"
exit
