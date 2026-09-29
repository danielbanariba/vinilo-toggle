# 🎶 vinilo-toggle

Escuchá tu **tocadiscos de vinilo** a través de la PC con un clic, en Linux (PipeWire + GNOME o KDE Plasma).

Un botón de **tornamesa** en la barra superior de GNOME o en el panel de KDE Plasma: clic para enrutar el Line-In a tus parlantes, clic de nuevo para cortar. El ícono cambia según el estado (brazo levantado ↔ brazo tocando + verde). Sin el falso indicador de "micrófono en uso".

---

## ¿Para qué sirve?

Si tu preamplificador / amplificador tiene **una sola entrada** (ya ocupada por la PC) y no podés enchufar el tocadiscos directo en la cadena analógica, esta herramienta usa la PC como **puente**: el vinilo entra por el **Line-In**, y se enruta a tu salida (que ya va al ampli) **dentro del grafo de PipeWire**, sin conversiones de más a nivel de aplicación y sin registrar un "stream de grabación".

```
Tocadiscos → Line-In de la PC → [pw-link directo] → Salida → Preamp → Amplificador → Parlantes
```

> Si tu ampli **sí** tiene una entrada de línea libre, no necesitás esto: andá analógico directo. Esta herramienta es para cuando la PC es tu único punto de entrada.

## ¿Por qué `pw-link` y no `module-loopback`?

`module-loopback` crea un *stream de grabación* sobre el Line-In → GNOME muestra el **indicador de micrófono** (privacidad). `pw-link` conecta los puertos directo en el grafo, **sin cliente de grabación**, así que GNOME no muestra nada. Atacamos la raíz, no ocultamos el ícono (eso sería un agujero de privacidad real).

> 🎚️ **¿Qué tan limpio suena?** El link directo es **bit-transparente** (sin resampling, sin volumen por software, sin DSP). Ver [docs/CALIDAD-DE-SEÑAL.md](docs/CALIDAD-DE-SEÑAL.md) para el análisis completo software vs hardware.

---

## Requisitos

- **PipeWire** con `pw-link` y `pactl` (WirePlumber/pipewire-pulse).
- **fish** shell (las funciones son fish; podés llamarlas desde cualquier lado con `fish -c`).
- Para el botón, **GNOME Shell 45+** (formato ESM; probado en **GNOME 50 / Wayland**) y/o **KDE Plasma 6** (probado en **Plasma 6.7 / Wayland**). Sin ninguno de los dos, los comandos de terminal andan igual.
- `amixer` (alsa-utils) — opcional, para ajustar niveles de captura.
- Una entrada **Line-In** (jack azul) o equivalente que exponga el puerto `analog-input-linein`.

## Instalación

```sh
git clone <URL-de-este-repo> vinilo-toggle
cd vinilo-toggle
./install.sh
```

El instalador detecta los escritorios por sus binarios, no por la sesión actual: funciona desde una TTY y con los dos instalados.

| Si encuentra | Instala |
|--------------|---------|
| (siempre) | funciones fish `vinilo-on` / `vinilo-off` / `vinilo-status` |
| `gnome-shell` | la extensión `vinilo@banar.local`, y la habilita en dconf |
| `plasmashell` | el plasmoide `local.vinilo` en `~/.local/share/plasma/plasmoids/` |

Después falta un paso, según el escritorio:

- **GNOME Wayland**: **cerrá sesión y volvé a entrar** (Wayland no recarga extensiones en vivo). Vas a ver el botón de tornamesa en la barra.
- **KDE Plasma**: el instalador no toca tu panel. Clic derecho en el panel → **Add Widgets…** (*Añadir elementos gráficos…*) → buscá **Vinilo Toggle** y arrastralo al panel. Si actualizaste y ya estaba en el panel, recargalo: `systemctl --user restart plasma-plasmashell`.

## Uso

| Cómo | Qué hace |
|------|----------|
| Clic en el botón de tornamesa (GNOME o KDE) | Prende/apaga el enrutado del vinilo |
| `vinilo-on` | Prende (desde la terminal) |
| `vinilo-off` | Apaga |
| `vinilo-status` | Imprime `on` / `off` |

El botón se **sincroniza con el estado real**: aunque prendas/apagues por terminal, el ícono se actualiza.

## Configuración (opcional)

Por defecto **auto-detecta** la entrada Line-In, la salida (misma placa) y el índice de placa ALSA. Para forzar valores, creá `~/.config/vinilo/config.fish`:

```fish
set -gx VINILO_SOURCE alsa_input.pci-0000_00_1f.3.analog-stereo
set -gx VINILO_SINK   alsa_output.pci-0000_00_1f.3.analog-stereo
set -gx VINILO_CARD   0
# Pares salida:entrada (estereo analogico estandar)
set -gx VINILO_PORTS  capture_FL:playback_FL capture_FR:playback_FR
# Nivel del ADC. 0dB = sin ganancia (lo mas limpio, el preamp ya da el nivel).
# Si tu preamp clippea, atenua con un valor negativo (ej "-6dB").
set -gx VINILO_CAPTURE 0dB
set -gx VINILO_BOOST   0
```

Para ver tus dispositivos:

```sh
pactl list short sources   # entradas
pactl list short sinks      # salidas
pw-link -o                  # puertos de salida (capture_*)
pw-link -i                  # puertos de entrada (playback_*)
```

## Troubleshooting

- **Ruido blanco / estática**: la ganancia de captura está demasiado alta. `vinilo-on` pone `Line Boost = 0` y el ADC en `0dB` (sin ganancia — el preamp ya da el nivel). **No uses `pactl set-source-volume` para esto**: en el ALC1220 mapea el ADC y de 40%+ lo clava en +30dB → estática. El nivel se ajusta con `VINILO_CAPTURE` (amixer), y el volumen, en el amplificador.
- **No suena nada**: confirmá que el cable está en el Line-In correcto y que tu salida (`VINILO_SINK`) es la que va al ampli. Probá `vinilo-status` (debe decir `on`).
- **El botón no aparece en GNOME**: en Wayland, relogueá. Verificá con `gnome-extensions info vinilo@banar.local` y los logs: `journalctl --user -b 0 -o cat | grep -i vinilo`.
- **El botón no aparece en KDE Plasma**, en este orden:
  1. ¿Está instalado? `kpackagetool6 --type Plasma/Applet --show local.vinilo` tiene que mostrar su `Path`. Si no, corré `./install.sh`.
  2. ¿Está en el panel? El instalador no lo agrega: **Add Widgets…** → **Vinilo Toggle**.
  3. ¿Actualizaste y sigue la versión vieja? Plasma la mantiene cargada hasta reiniciar el panel: `systemctl --user restart plasma-plasmashell`.
  4. Logs: `journalctl --user -b 0 -o cat | grep -i vinilo`.
- **Sigue el ícono de micrófono**: asegurate de NO tener un `module-loopback` viejo cargado: `pactl list short modules | grep loopback` → si hay, `vinilo-off` lo limpia.

## Desinstalar

```sh
./uninstall.sh
```

Corta el link si estaba activo y borra lo que encuentre: las funciones fish, la extensión GNOME y el plasmoide KDE. En GNOME, relogueá; en KDE, si el botón estaba en el panel, quitalo a mano.

## Cómo funciona (por dentro)

```
fish/functions/                      vinilo-on, vinilo-off, vinilo-status, _vinilo_devices
gnome-extension/vinilo@banar.local/  botón para GNOME Shell (JavaScript)
kde-plasmoid/local.vinilo/           botón para KDE Plasma 6 (QML)
install.sh, uninstall.sh             detectan GNOME y KDE por sus binarios
docs/                                análisis de calidad de señal
```

- `_vinilo_devices.fish` resuelve `SOURCE`/`SINK`/`CARD`/`PORTS` (auto-detección + override).
- `vinilo-on` ajusta niveles, pone la entrada en Line-In y crea los `pw-link` salida→entrada.
- `vinilo-off` borra esos links.
- `vinilo-status` parsea `pw-link -l` y reporta si el link específico capture→playback existe.
- La extensión GNOME es un `PanelMenu.Button` sin menú que llama a esas funciones vía `fish -c` y refleja el estado con dos íconos symbolic (recoloreados por el shell; verde cuando está activo).
- El plasmoide KDE hace lo mismo en QML: llama a esas funciones vía `fish -c`, consulta `vinilo-status` cada 10 s y usa los mismos dos íconos (verde cuando está activo).

## Licencia

MIT — ver [LICENSE](LICENSE).
