#!/bin/zsh
# Testa o app inteiro sem tocar nos arquivos de ninguém: app/testes/fluxo.sh <pasta das fotos>
# Pasta pessoal falsa com caches de mentira, configuração separada e simulação ligada.
set -e
cd "${0:A:h}/.."
dest=${1:?diga a pasta das fotos}; mkdir -p "$dest"; dest=${dest:A}
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
casa=$tmp/casa; mkdir -p "$casa/Library/Logs" "$tmp/conf"
encher() { mkdir -p "$casa/$1"; mkfile -n ${2}m "$casa/$1/x"; dd if=/dev/zero of="$casa/$1/x" bs=1m count=$2 2>/dev/null; }
encher Library/Caches/Codex 90; encher .npm/_cacache 50; encher Library/Caches/pip 30
encher Library/Caches/pnpm 20;  encher Library/Caches/Yarn 12; encher Documents 40
mkdir -p "$casa"/pasta{1..12}
print "META_GB=20" > "$tmp/conf/config"
print -r -- '{"tag_name":"v99.0.0"}' > "$tmp/latest"   # versão nova de mentira, com um .dmg que não existe
swiftc -swift-version 5 -parse-as-library -D FOTOS Marca.swift Mapa.swift Movimento.swift Motor.swift Telas.swift DiskGrid.swift testes/Fluxo.swift -o "$tmp/fluxo"
export DISKGRID_API="file://$tmp/latest" DISKGRID_DMG="file://$tmp/nada.dmg" DISKGRID_DESTINO="$tmp/Apps"
for n in "03 Música" "Ação e reação" $'Nu\xcc\x81mero' "Notas 🎵" "日本語" 'Com "aspas" & \\barra'; do
  mkdir -p "$tmp/nomes/$n"; dd if=/dev/zero of="$tmp/nomes/$n/x" bs=1m count=2 2>/dev/null
done
# daqui em diante, sem idioma definido, como o Finder abre o app
unset LANG LC_ALL LC_CTYPE
DISKGRID_DIR="$tmp/conf" ../bin/diskgrid dados pasta "$tmp/nomes" > "$tmp/nomes.json"
plutil -convert xml1 -o "$tmp/nomes.xml" "$tmp/nomes.json" && [[ $(plutil -extract itens raw "$tmp/nomes.json") == 6 ]] || { cat "$tmp/nomes.json"; print "✗ nomes com acento: JSON quebrado"; exit 1; }
for i in {0..5}; do c=$(plutil -extract itens.$i.cam raw "$tmp/nomes.json"); [[ -d $c ]] || { print -r -- "✗ nome quebrado: $c"; exit 1; }; done
print "✓ nomes com acento, emoji e aspas chegam inteiros"
HOME=$casa DISKGRID_CLI="$PWD/../bin/diskgrid" DISKGRID_DIR="$tmp/conf" DISKGRID_SIMULAR=lento "$tmp/fluxo" "$dest"
