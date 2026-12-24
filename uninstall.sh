#!/bin/zsh
# Remove o DiskGrid por completo, mesmo se você só arrastou o app pra Lixeira.
# Funciona de qualquer lugar:
#   zsh -c "$(curl -fsSL https://raw.githubusercontent.com/luizfelipermoraes/diskgrid/main/uninstall.sh)"
launchctl bootout "gui/$(id -u)/io.github.luizfelipermoraes.diskgrid.vigia" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/io.github.luizfelipermoraes.diskgrid.vigia.plist"
pkill -x DiskGrid 2>/dev/null
rm -rf "/Applications/DiskGrid.app" "$HOME/Applications/DiskGrid.app"
rm -f "$HOME/.local/bin/diskgrid"
rm -rf "$HOME/.claude/skills/diskgrid" "$HOME/.codex/skills/diskgrid" "$HOME/.config/diskgrid"
tccutil reset All io.github.luizfelipermoraes.diskgrid >/dev/null 2>&1
print -r -- "✓ DiskGrid removido por completo. (O histórico fica em ~/Library/Logs/diskgrid.log)"
