#!/bin/zsh
# Fotografa as telas do app com dados de exemplo: app/testes/fotos.sh <pasta de destino>
set -e
cd "${0:A:h}/.."
dest=${1:?diga a pasta de destino}; mkdir -p "$dest"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
swiftc -swift-version 5 -parse-as-library -D FOTOS Marca.swift Mapa.swift Movimento.swift Motor.swift Telas.swift DiscoLivre.swift testes/Fotos.swift -o "$tmp/fotos"
"$tmp/fotos" "$dest"
