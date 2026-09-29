#!/usr/bin/env bash
# Desinstalador de vinilo-toggle.
set -euo pipefail

UUID="vinilo@banar.local"
PLASMOID_ID="local.vinilo"
FISH_DEST="${XDG_CONFIG_HOME:-$HOME/.config}/fish/functions"
EXT_DEST="${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions/$UUID"
PLASMOID_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids"

ok() { printf '  \033[32m✓\033[0m %s\n' "$1"; }

printf '\033[1m%s\033[0m\n' "vinilo-toggle — desinstalando"

# Cortar cualquier link activo antes de irse
command -v fish >/dev/null 2>&1 && fish -c vinilo-off >/dev/null 2>&1 || true

# Funciones fish
for f in vinilo-on vinilo-off vinilo-status _vinilo_devices; do
  rm -f "$FISH_DEST/$f.fish"
done
ok "funciones fish removidas"

# Deshabilitar la extension solo con GNOME Shell instalado: sin el no hay
# schema org.gnome.shell que tocar. Los archivos se borran igual si quedaron
# (por ejemplo, despues de desinstalar GNOME).
has_gnome=0
command -v gnome-shell >/dev/null 2>&1 && has_gnome=1
if [ "$has_gnome" -eq 1 ]; then
  if command -v gnome-extensions >/dev/null 2>&1; then
    gnome-extensions disable "$UUID" 2>/dev/null || true
  fi
  if command -v gsettings >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    python3 - "$UUID" <<'PY' || true
import subprocess, ast, sys
uuid = sys.argv[1]
cur = subprocess.run(['gsettings','get','org.gnome.shell','enabled-extensions'],
                     capture_output=True, text=True).stdout.strip()
try:
    lst = ast.literal_eval(cur) if cur.startswith('[') else []
except Exception:
    lst = []
if uuid in lst:
    lst.remove(uuid)
    val = '[' + ', '.join("'%s'" % x for x in lst) + ']'
    subprocess.run(['gsettings','set','org.gnome.shell','enabled-extensions', val], check=True)
PY
  fi
fi
if [ -d "$EXT_DEST" ]; then
  rm -rf "$EXT_DEST"
  ok "extension GNOME removida"
fi

# Plasmoide KDE, si esta instalado. kpackagetool6 (si esta) apunta al mismo
# directorio que se chequea aca; el rm -rf cubre lo que quede o su ausencia.
removed_plasmoid=0
if [ -d "$PLASMOID_DIR/$PLASMOID_ID" ]; then
  if command -v kpackagetool6 >/dev/null 2>&1; then
    kpackagetool6 --type Plasma/Applet --packageroot "$PLASMOID_DIR" \
      --remove "$PLASMOID_ID" >/dev/null 2>&1 || true
  fi
  rm -rf "${PLASMOID_DIR:?}/$PLASMOID_ID"
  removed_plasmoid=1
  ok "plasmoide KDE removido"
fi

if [ "$has_gnome" -eq 1 ]; then
  echo "Listo. Relogueá para que GNOME la descargue del todo."
else
  echo "Listo."
fi
if [ "$removed_plasmoid" -eq 1 ]; then
  echo "  • En KDE Plasma: si el botón estaba en el panel, quitalo del panel a mano."
fi
