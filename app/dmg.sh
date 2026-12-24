#!/bin/zsh
# Gera o que vai em cada versão publicada no GitHub: app/build/DiskGrid.dmg e o .sha256 dele.
# Gera também o DiscoLivre.dmg: a 2.2, do nome antigo, se atualiza por ele. O app dentro é o mesmo
# e troca o nome da própria pasta ao abrir.
set -e
cd "${0:A:h}"
./build.sh
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/raiz"
ditto "build/DiskGrid.app" "$tmp/raiz/DiskGrid.app"
ln -s /Applications "$tmp/raiz/Applications"
# a janela em blocos: fundo (janela.swift), tamanho e lugar dos ícones (janela.dsstore, feito por janela.py)
swiftc -swift-version 5 -parse-as-library janela.swift -o "$tmp/janela"
"$tmp/janela" "$tmp"
mkdir "$tmp/raiz/.fundo"
tiffutil -cathidpicheck "$tmp/janela.png" "$tmp/janela@2x.png" -out "$tmp/raiz/.fundo/janela.tiff" 2>/dev/null
cp janela.dsstore "$tmp/raiz/.DS_Store"
hdiutil create -quiet -volname "DiskGrid" -srcfolder "$tmp/raiz" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov build/DiskGrid.dmg
mkdir "$tmp/passagem"
ditto "build/DiskGrid.app" "$tmp/passagem/Disco Livre.app"
hdiutil create -quiet -volname "DiskGrid" -srcfolder "$tmp/passagem" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov build/DiscoLivre.dmg
cd build
shasum -a 256 DiskGrid.dmg > DiskGrid.dmg.sha256
shasum -a 256 DiscoLivre.dmg > DiscoLivre.dmg.sha256
print -r -- "✓ app/build/DiskGrid.dmg ($(du -h DiskGrid.dmg | cut -f1 | tr -d ' '))"
