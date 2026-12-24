#!/bin/zsh
# Gera app/build/DiscoLivre.dmg e o .sha256 dele: o que vai em cada versão publicada no GitHub.
set -e
cd "${0:A:h}"
./build.sh
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/raiz"
ditto "build/Disco Livre.app" "$tmp/raiz/Disco Livre.app"
ln -s /Applications "$tmp/raiz/Applications"
cp janela.dsstore "$tmp/raiz/.DS_Store"   # tamanho da janela e lugar dos dois ícones
hdiutil create -quiet -volname "Disco Livre" -srcfolder "$tmp/raiz" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov build/DiscoLivre.dmg
cd build
shasum -a 256 DiscoLivre.dmg > DiscoLivre.dmg.sha256
print -r -- "✓ app/build/DiscoLivre.dmg ($(du -h DiscoLivre.dmg | cut -f1 | tr -d ' '))"
