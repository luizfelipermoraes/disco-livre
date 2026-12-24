#!/bin/zsh
# Testa a instalação e a atualização pelo .dmg sem tocar no app instalado: pastas falsas e nada de internet.
# Precisa de app/build/DiscoLivre.dmg (app/dmg.sh).
cd "${0:A:h}/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
falhas=0
confere() { if eval "$2"; then print -r -- "✓ $1"; else print -r -- "✗ $1"; (( falhas++ )); fi }
sobras() { ls -A "$tmp/Apps" | grep -c novo; }

export HOME=$tmp/casa DISCO_LIVRE_DIR=$tmp/conf DISCO_LIVRE_DESTINO=$tmp/Apps DISCO_LIVRE_NAO_ABRIR=1 TMPDIR=$tmp/temp/
mkdir -p "$HOME/Library/Logs" "$tmp/temp" "$tmp/pub"
cp app/build/DiscoLivre.dmg app/build/DiscoLivre.dmg.sha256 "$tmp/pub/"
export DISCO_LIVRE_DMG="file://$tmp/pub/DiscoLivre.dmg" DISCO_LIVRE_API="file://$tmp/pub/latest"
app="$tmp/Apps/Disco Livre.app"; info="$app/Contents/Info"
versao=$(sed -n 's/^VERSAO="\(.*\)"/\1/p' bin/disco-livre)

./instalar.sh >/dev/null; rc=$?
confere "instala do zero" '(( rc == 0 )) && [[ $(defaults read "$info" CFBundleShortVersionString) == $versao ]]'
confere "o app instalado está íntegro" 'codesign --verify --deep --strict "$app"'
confere "sem quarentena" '! xattr -r "$app" | grep -q quarantine'

print velho > "$app/marca-antiga"
print -r -- '{"tag_name": "v99.0.0", "name": "x"}' > "$tmp/pub/latest"
confere "acha a versão nova" '[[ $(bin/disco-livre dados versao) == "{\"nova\":\"99.0.0\"}" ]]'
bin/disco-livre atualizar >/dev/null; rc=$?
confere "atualiza por cima" '(( rc == 0 )) && [[ -d $app && ! -e $app/marca-antiga ]]'

print -r -- "{\"tag_name\":\"v$versao\"}" > "$tmp/pub/latest"
confere "em dia: não oferece nada" '[[ $(bin/disco-livre dados versao) == "{\"nova\":\"\"}" ]]'
print -r -- '{"tag_name":"v2.0.9"}' > "$tmp/pub/latest"
confere "versão mais velha não conta" '[[ $(bin/disco-livre dados versao) == "{\"nova\":\"\"}" ]]'

print atual > "$app/marca"
print -r -- "0000  DiscoLivre.dmg" > "$tmp/pub/DiscoLivre.dmg.sha256"
./instalar.sh >/dev/null 2>&1; rc=$?
confere "arquivo diferente do publicado: recusa e mantém o app" '(( rc != 0 )) && [[ -e $app/marca ]]'
rm "$tmp/pub/latest" "$tmp/pub/DiscoLivre.dmg"
./instalar.sh >/dev/null 2>&1; rc=$?
confere "sem internet: avisa e mantém o app" '(( rc != 0 )) && [[ -e $app/marca ]]'
bin/disco-livre dados versao >/dev/null; rc=$?
confere "sem internet: não inventa versão" '(( rc != 0 ))'
confere "não deixa sobras nem disco montado" '(( $(sobras) == 0 )) && [[ -z $(ls -A "$tmp/temp") ]] && ! mount | grep -q "$tmp"'
(( falhas == 0 )) && print "tudo certo" || { print "$falhas falha(s)"; exit 1; }
