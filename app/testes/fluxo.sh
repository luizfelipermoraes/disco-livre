#!/bin/zsh
# Testa o app inteiro sem tocar nos arquivos de ninguém: app/testes/fluxo.sh <pasta das fotos>
# Pasta pessoal falsa com caches de mentira, configuração separada e simulação ligada.
set -e
cd "${0:A:h}/.."
dest=${1:?diga a pasta das fotos}; mkdir -p "$dest"; dest=${dest:A}
tmp=$(mktemp -d)   # o macOS limpa sozinho
casa=$tmp/casa; mkdir -p "$casa/Library/Logs" "$tmp/conf"
encher() { mkdir -p "$casa/$1"; mkfile -n ${2}m "$casa/$1/x"; dd if=/dev/zero of="$casa/$1/x" bs=1m count=$2 2>/dev/null; }
encher Library/Caches/Codex 90; encher .npm/_cacache 50; encher Library/Caches/pip 30
encher Library/Caches/pnpm 20;  encher Library/Caches/Yarn 12; encher Documents 40
mkdir -p "$casa"/pasta{1..12}
print "META_GB=20" > "$tmp/conf/config"
print -r -- '{"tag_name":"v99.0.0"}' > "$tmp/latest"   # versão nova de mentira, com um .dmg que não existe
swiftc -swift-version 5 -parse-as-library -D FOTOS Marca.swift Mapa.swift Movimento.swift Motor.swift Telas.swift DiscoLivre.swift testes/Fluxo.swift -o "$tmp/fluxo"
export DISCO_LIVRE_API="file://$tmp/latest" DISCO_LIVRE_DMG="file://$tmp/nada.dmg" DISCO_LIVRE_DESTINO="$tmp/Apps"
HOME=$casa DISCO_LIVRE_CLI="$PWD/../bin/disco-livre" DISCO_LIVRE_DIR="$tmp/conf" DISCO_LIVRE_SIMULAR=lento "$tmp/fluxo" "$dest"
