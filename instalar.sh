#!/bin/zsh
# Baixa o projeto e instala. Precisa de acesso ao repositório e das Ferramentas de Linha de Comando da Apple.
#   ./instalar.sh [opções do install.sh]
set -e
tmp=$(mktemp -d)
print -r -- "Baixando o Disco Livre…"
git clone --quiet --depth 1 https://github.com/luizfelipermoraes/disco-livre.git "$tmp/disco-livre"
"$tmp/disco-livre/install.sh" "$@"
