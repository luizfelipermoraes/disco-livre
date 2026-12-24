#!/bin/zsh
# Testa a instalação, a atualização pelo .dmg e a passagem do nome antigo sem tocar no app instalado: pastas falsas e nada de internet.
# Precisa de app/build/DiskGrid.dmg (app/dmg.sh).
cd "${0:A:h}/../.."
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
falhas=0
confere() { if eval "$2"; then print -r -- "✓ $1"; else print -r -- "✗ $1"; (( falhas++ )); fi }
sobras() { ls -A "$tmp/Apps" | grep -c novo; }

export HOME=$tmp/casa DISKGRID_DIR=$tmp/conf DISKGRID_DESTINO=$tmp/Apps DISKGRID_NAO_ABRIR=1 TMPDIR=$tmp/temp/
mkdir -p "$HOME/Library/Logs" "$tmp/temp" "$tmp/pub"
cp app/build/DiskGrid.dmg app/build/DiskGrid.dmg.sha256 "$tmp/pub/"
export DISKGRID_DMG="file://$tmp/pub/DiskGrid.dmg" DISKGRID_API="file://$tmp/pub/latest"
app="$tmp/Apps/DiskGrid.app"; info="$app/Contents/Info"
versao=$(sed -n 's/^VERSAO="\(.*\)"/\1/p' bin/diskgrid)

./instalar.sh >/dev/null; rc=$?
confere "instala do zero" '(( rc == 0 )) && [[ $(defaults read "$info" CFBundleShortVersionString) == $versao ]]'
confere "o app instalado está íntegro" 'codesign --verify --deep --strict "$app"'
confere "sem quarentena" '! xattr -r "$app" | grep -q quarantine'

print velho > "$app/marca-antiga"
print -r -- '{"tag_name": "v99.0.0", "name": "x"}' > "$tmp/pub/latest"
confere "acha a versão nova" '[[ $(bin/diskgrid dados versao) == "{\"nova\":\"99.0.0\"}" ]]'
bin/diskgrid atualizar >/dev/null; rc=$?
confere "atualiza por cima" '(( rc == 0 )) && [[ -d $app && ! -e $app/marca-antiga ]]'

print -r -- "{\"tag_name\":\"v$versao\"}" > "$tmp/pub/latest"
confere "em dia: não oferece nada" '[[ $(bin/diskgrid dados versao) == "{\"nova\":\"\"}" ]]'
print -r -- '{"tag_name":"v2.0.9"}' > "$tmp/pub/latest"
confere "versão mais velha não conta" '[[ $(bin/diskgrid dados versao) == "{\"nova\":\"\"}" ]]'

print atual > "$app/marca"
print -r -- "0000  DiskGrid.dmg" > "$tmp/pub/DiskGrid.dmg.sha256"
./instalar.sh >/dev/null 2>&1; rc=$?
confere "arquivo diferente do publicado: recusa e mantém o app" '(( rc != 0 )) && [[ -e $app/marca ]]'
rm "$tmp/pub/latest" "$tmp/pub/DiskGrid.dmg"
./instalar.sh >/dev/null 2>&1; rc=$?
confere "sem internet: avisa e mantém o app" '(( rc != 0 )) && [[ -e $app/marca ]]'
bin/diskgrid dados versao >/dev/null; rc=$?
confere "sem internet: não inventa versão" '(( rc != 0 ))'
confere "não deixa sobras nem disco montado" '(( $(sobras) == 0 )) && [[ -z $(ls -A "$tmp/temp") ]] && ! mount | grep -q "$tmp"'

# ── quem vem do Disco Livre (o nome antigo, até a 2.2) ──
export DISKGRID_TESTE=$tmp/anotado   # tarefas e permissões do Mac: só anota
unset DISKGRID_DIR                   # a configuração agora fica na pasta pessoal falsa
velho() { git show v2.2.0:$1; }
caso=0
montar_antigo() {   # $1 = nosso | original (o de outro autor, que usa os mesmos lugares)
  base=$tmp/caso$((++caso))   # uma pasta pessoal nova por caso: o teste não apaga nada para recomeçar
  export HOME=$base/casa DISKGRID_DESTINO=$base/Apps
  app="$base/Apps/DiskGrid.app" antigo="$base/Apps/Disco Livre.app" conf="$HOME/.config/disco-livre"
  novo="$HOME/.config/diskgrid/config" tarefa="$HOME/Library/LaunchAgents/com.disco-livre.vigia.plist"
  mkdir -p "$antigo/Contents/Resources" "$conf" "$HOME"/{.local/bin,.claude/skills/disco-livre,.codex/skills,Library/Logs,Library/LaunchAgents}
  velho bin/disco-livre > "$HOME/.local/bin/disco-livre"
  [[ $1 == original ]] && sed -i '' 's/^cmd_mapa()/cmd_outra()/' "$HOME/.local/bin/disco-livre"
  cp "$HOME/.local/bin/disco-livre" "$antigo/Contents/Resources/disco-livre"
  print "META_GB=42\nAUTO_LIMPEZA=sim" > "$conf/config"; print 1 > "$conf/via-app"
  print x > "$tarefa"; print "linha antiga" > "$HOME/Library/Logs/disco-livre.log"
  : > "$DISKGRID_TESTE"
}
mkdir "$tmp/passagem"
( cd app && swiftc -swift-version 5 -parse-as-library -D FOTOS Marca.swift Mapa.swift Movimento.swift Motor.swift Telas.swift DiskGrid.swift testes/Passagem.swift -o "$tmp/passagem/passagem" ) || exit 1
cp bin/diskgrid "$tmp/passagem/diskgrid"; cp -R skill/diskgrid "$tmp/passagem/skill-diskgrid"

montar_antigo nosso
"$tmp/passagem/passagem" >/dev/null
confere "passagem: mantém a meta e a limpeza automática" 'grep -q "^META_GB=42" "$novo" && grep -q "^AUTO_LIMPEZA=sim" "$novo"'
confere "passagem: a vigilância segue ligada, com o nome novo" '[[ -f $HOME/Library/LaunchAgents/io.github.luizfelipermoraes.diskgrid.vigia.plist && ! -e $tarefa ]]'
confere "passagem: tira o comando, a skill e a configuração antigos" '[[ -x $HOME/.local/bin/diskgrid && -d $HOME/.claude/skills/diskgrid && ! -e $HOME/.local/bin/disco-livre && ! -e $HOME/.claude/skills/disco-livre && ! -e $conf ]]'
confere "passagem: o app antigo vai para a Lixeira" '[[ ! -e $antigo && -n $(ls -d "$HOME/.Trash/Disco Livre"*) ]]'
confere "passagem: o histórico continua" 'grep -q "linha antiga" "$HOME/Library/Logs/diskgrid.log"'
confere "passagem: na segunda vez não há nada a fazer" '[[ $("$tmp/passagem/passagem") == "nada a fazer" ]]'

montar_antigo nosso; rm "$tarefa"
"$tmp/passagem/passagem" >/dev/null
confere "passagem: vigilância desligada continua desligada" '[[ -z $(ls -A "$HOME/Library/LaunchAgents") ]] && grep -q "^META_GB=42" "$novo"'

montar_antigo original; antes=$(cd "$base" && find Apps casa -type f -exec shasum {} + | sort)
bin/diskgrid migrar >/dev/null
confere "o Disco Livre original, de outro autor, fica como estava" '[[ $(cd "$base" && find Apps casa -type f -exec shasum {} + | sort) == $antes && ! -s $DISKGRID_TESTE ]]'

# a 2.2 de verdade se atualiza pelo DiscoLivre.dmg
montar_antigo nosso; velho instalar.sh > "$tmp/instalar-2.2.sh"
cp app/build/DiscoLivre.dmg app/build/DiscoLivre.dmg.sha256 "$tmp/pub/"
DISCO_LIVRE_DMG="file://$tmp/pub/DiscoLivre.dmg" DISCO_LIVRE_DESTINO=$base/Apps DISCO_LIVRE_NAO_ABRIR=1 zsh "$tmp/instalar-2.2.sh" >/dev/null; rc=$?
confere "a 2.2 publicada aceita a versão nova" '(( rc == 0 )) && [[ $(defaults read "$antigo/Contents/Info" CFBundleShortVersionString) == $versao ]]'
bin/diskgrid migrar >/dev/null
confere "a passagem não joga fora a versão nova" '[[ -d $antigo ]]'
"$antigo/Contents/MacOS/DiskGrid" >/dev/null 2>&1 & pid=$!
for i in {1..100}; do kill -0 $pid 2>/dev/null || break; sleep 0.1; done; kill $pid 2>/dev/null
confere "ao abrir, a pasta vira DiskGrid.app" '[[ -d $app && ! -e $antigo ]] && codesign --verify --deep --strict "$app"'

print x > "$base/Apps/outro"; bin/diskgrid desinstalar >/dev/null
confere "desinstala só o que é dele" '[[ ! -e $app && -e $base/Apps/outro && ! -e $HOME/.config/diskgrid ]]'

(( falhas == 0 )) && print "tudo certo" || { print "$falhas falha(s)"; exit 1; }
