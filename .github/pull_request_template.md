> **Escribir para quien revisa.** La descripción debe leerse en un minuto: qué cambia, por
> qué, y qué mirar con atención. Sin tablas, sin secciones decorativas, sin repetir lo que
> el diff ya muestra. Si no entra en pocas líneas, el PR es demasiado grande: dividirlo.
> El detalle técnico va en el issue o en el mensaje del commit.
>
> **Un diagrama cuando explique mejor que el texto.** Para flujos, orden de ejecución o
> relaciones entre componentes, un diagrama reemplaza párrafos: incluirlo en lugar de
> describirlos en prosa, no además de.

## 📝 Descripción
<!-- Resumen de los cambios siguiendo el formato del commit template -->
<!-- Ejemplo: :sparkles: feat(kde): agregar botón para KDE Plasma 6 -->

**Contexto detallado:**
<!-- Qué cambia y por qué, en pocas líneas. Mencionar incidencias vinculadas (Closes #123) -->

---

## 🧪 Verificación Técnica
- [ ] **Sintaxis**: `bash -n install.sh uninstall.sh` y `fish -n` sobre `fish/functions/*.fish` pasan, y los `metadata.json` son JSON válido.
- [ ] **Instalación aislada**: `install.sh` (dos veces: nueva y actualización) y `uninstall.sh` corrieron con `HOME`, `XDG_CONFIG_HOME` y `XDG_DATA_HOME` en un directorio temporal.
- [ ] **Escritorio**: si cambió la extensión o el plasmoide, se probó el botón en GNOME o en KDE Plasma (encender, apagar, estado).
- [ ] **Audio**: si cambiaron las funciones fish, `vinilo-on`, `vinilo-status` y `vinilo-off` funcionaron con la tornamesa conectada.
- [ ] **Repositorio público**: el cambio no agrega credenciales, rutas personales ni datos privados.

---

## 📸 Anexos (Opcional)
<!-- Capturas del botón en la barra o salida de vinilo-status si aplica -->
