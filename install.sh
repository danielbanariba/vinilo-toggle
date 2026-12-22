#!/usr/bin/env bash
# Instalador de vinilo-toggle: funciones fish + el boton de cada escritorio
# instalado (extension de GNOME Shell y/o plasmoide de KDE Plasma).
set -euo pipefail

UUID="vinilo@banar.local"
PLASMOID_ID="local.vinilo"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

FISH_DEST="${XDG_CONFIG_HOME:-$HOME/.config}/fish/functions"
EXT_DEST="${XDG_DATA_HOME:-$HOME/.local/share}/gnome-shell/extensions/$UUID"
PLASMOID_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/plasma/plasmoids"

bold() { printf '\033[1m%s\033[0m\n' "$1"; }
ok()   { printf '  \033[32m✓\033[0m %s\n' "$1"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$1"; }

bold "vinilo-toggle — instalando"

# --- Dependencias ---
bold "Chequeando dependencias…"
missing=0
for cmd in pw-link pactl awk; do
  if command -v "$cmd" >/dev/null 2>&1; then ok "$cmd"; else warn "FALTA: $cmd"; missing=1; fi
done
command -v fish    >/dev/null 2>&1 && ok "fish"    || { warn "FALTA: fish (las funciones lo necesitan)"; missing=1; }
command -v amixer  >/dev/null 2>&1 && ok "amixer"  || warn "amixer ausente (opcional: ajuste de niveles)"
[ "$missing" -eq 1 ] && warn "Instala lo que falta antes de seguir (pipewire, fish…)."

# --- Escritorios ---
# Se detectan por el binario instalado, no por XDG_CURRENT_DESKTOP: asi el
# instalador funciona desde una TTY y en equipos con mas de un escritorio.
# gsettings no sirve de pista: viene con glib2 aunque GNOME no este, y sin
# GNOME Shell el schema org.gnome.shell no existe.
bold "Detectando escritorios…"
has_gnome=0; has_kde=0
if command -v gnome-shell >/dev/null 2>&1; then
  has_gnome=1; ok "gnome-shell ($(gnome-shell --version 2>/dev/null | awk '{print $3}'))"
fi
if command -v plasmashell >/dev/null 2>&1; then
  has_kde=1; ok "plasmashell (KDE Plasma)"
fi
if [ "$has_gnome" -eq 0 ] && [ "$has_kde" -eq 0 ]; then
  warn "No encontre GNOME Shell ni KDE Plasma: solo se instalan las funciones fish (sin boton en la barra)."
fi

# --- Funciones fish ---
bold "Instalando funciones fish en $FISH_DEST"
mkdir -p "$FISH_DEST"
cp "$HERE"/fish/functions/*.fish "$FISH_DEST/"
ok "vinilo-on / vinilo-off / vinilo-status / _vinilo_devices"

# --- Extension GNOME (solo con GNOME Shell instalado) ---
if [ "$has_gnome" -eq 1 ]; then
  bold "Instalando extension GNOME en $EXT_DEST"
  rm -rf "$EXT_DEST"
  mkdir -p "$EXT_DEST"
  cp -r "$HERE/gnome-extension/$UUID/." "$EXT_DEST/"
  ok "archivos copiados"

  # --- Habilitar extension ---
  if command -v gsettings >/dev/null 2>&1; then
    if command -v python3 >/dev/null 2>&1; then
      python3 - "$UUID" <<'PY' && ok "extension habilitada en dconf"
import subprocess, ast, sys
uuid = sys.argv[1]
cur = subprocess.run(['gsettings','get','org.gnome.shell','enabled-extensions'],
                     capture_output=True, text=True).stdout.strip()
try:
    lst = ast.literal_eval(cur) if cur.startswith('[') else []
except Exception:
    lst = []
if uuid not in lst:
    lst.append(uuid)
    val = '[' + ', '.join("'%s'" % x for x in lst) + ']'
    subprocess.run(['gsettings','set','org.gnome.shell','enabled-extensions', val], check=True)
subprocess.run(['gsettings','set','org.gnome.shell','disable-user-extensions','false'], check=False)
PY
    else
      gnome-extensions enable "$UUID" 2>/dev/null && ok "extension habilitada" \
        || warn "No pude habilitarla automaticamente. Hacelo tras reloguear: gnome-extensions enable $UUID"
    fi
  else
    warn "gsettings ausente: habilita la extension a mano tras reloguear."
  fi
fi

# --- Plasmoide KDE (solo con KDE Plasma instalado) ---
# La copia nueva se arma al lado (mismo filesystem, fuera del directorio que
# escanea Plasma) y reemplaza a la instalada solo cuando quedo completa: si la
# copia falla, el plasmoide que ya andaba queda intacto. El panel no se toca.
plasmoid_upgrade=0
if [ "$has_kde" -eq 1 ]; then
  bold "Instalando plasmoide KDE en $PLASMOID_DIR/$PLASMOID_ID"
  mkdir -p "$PLASMOID_DIR"
  stage="$(dirname "$PLASMOID_DIR")/.staging-$PLASMOID_ID"
  if [ -d "$PLASMOID_DIR/$PLASMOID_ID" ]; then plasmoid_upgrade=1; fi
  rm -rf "$stage"
  cp -r "$HERE/kde-plasmoid/$PLASMOID_ID" "$stage" \
    || { rm -rf "$stage"; warn "No pude copiar el plasmoide: el instalado quedo como estaba."; exit 1; }
  rm -rf "${PLASMOID_DIR:?}/$PLASMOID_ID" && mv "$stage" "$PLASMOID_DIR/$PLASMOID_ID" \
    || { warn "No pude reemplazar $PLASMOID_DIR/$PLASMOID_ID"; exit 1; }
  if [ "$plasmoid_upgrade" -eq 1 ]; then ok "plasmoide actualizado"; else ok "plasmoide instalado"; fi
fi

echo
bold "Listo."
echo "  • Comandos:  vinilo-on   vinilo-off   vinilo-status"
if [ "$has_gnome" -eq 1 ]; then
  echo "  • En GNOME Wayland: CERRÁ SESIÓN y volvé a entrar para ver el botón en la barra."
fi
if [ "$has_kde" -eq 1 ]; then
  echo "  • En KDE Plasma: clic derecho en el panel → Add Widgets… (Añadir elementos gráficos…),"
  echo "      buscá \"Vinilo Toggle\" y arrastralo al panel. El instalador no toca tu panel."
  if [ "$plasmoid_upgrade" -eq 1 ]; then
    echo "  • Si ya estaba en el panel, recargalo para que tome la versión nueva:"
    echo "      systemctl --user restart plasma-plasmashell"
  fi
fi
echo "  • Override de dispositivos (opcional): ~/.config/vinilo/config.fish"
echo "      set -gx VINILO_SINK   <tu_sink>"
echo "      set -gx VINILO_SOURCE <tu_source>"
