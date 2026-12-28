# OmaTop

> Monitor visual de sistema modernizado tipo `btop` para **Omarchy**, escrito en **[Blood](https://blood-lang.org/)** (`0.0.25`) + **[BloodHeroUI](https://github.com/Porabuild/BloodHeroUI)** (`v0.2.0`), diseñado para ser legible por cualquier usuario de Linux.

## Características principales

* **Interfaz GPU nativa (Vulkan / Wayland / X11):** sin Electron, sin WebView y sin GTK, renderizada directamente con Blood `pkg/ui` + BloodHeroUI `v0.2.0` (`hero.area_chart`, `hero.sparkline`, `hero.drawer`, `hero.modal`, `hero.alert_dialog`, `hero.dropdown`, `hero.table`, `hero.tooltip`).
* **Tooltips educativos concisos en todos los títulos y etiquetas técnicas:** explican en lenguaje claro **qué es** cada concepto (`Load Average`, `iowait`, `Caché y Buffers`, `Swap/zram`, `VRAM/GTT`, `IOPS`, `RX/TX`, `PID`, `RES/VIRT/SHR`, `Nice`, `R/S/T/D/Z`, sensores de batería) sin repetir valores numéricos ni saturar la pantalla.
* **Sincronización nativa con temas de Omarchy:** lee automáticamente `~/.local/state/omarchy/current/theme/colors.toml` (**Omarchy 4.0 Quattro**) con fallback a `~/.config/omarchy/current/theme/colors.toml` (**Omarchy 3.x**), más 5 presets incluidos (`Tokyo Night`, `Catppuccin Mocha`, `Gruvbox Dark`, `BloodRed`, `Flexoki Light`) dentro de **`⚙ Configuración`**.
* **CPU en vivo + Historial de 10 minutos:** gráfica apilada nativa (`Apps`, `Sistema`, `Espera disco`) con switch `En vivo / Historial 10m` en la esquina superior derecha y desglose por núcleo.
* **Memoria pensada para humanos:** prioriza **RAM Disponible** en lugar de asustar con el uso de Caché/Buffers, con desglose de Apps, Caché, Libre y Swap/zram.
* **GPU segura para laptops + Disco + Red:** detecta GPUs sin despertar dGPUs NVIDIA suspendidas (`runtime_status == suspended`), y lista discos físicos (MB/s, IOPS, % activo) e interfaces de red (`RX`/`TX`).
* **Todos los ventiladores y sensores térmicos (`/sys/class/hwmon`):** descubrimiento dinámico de todos los ventiladores (`RPM`) y todas las sondas de temperatura del hardware.
* **Panel lateral `hero.drawer` de Batería y Energía (descubrimiento total):** muestra todas las mediciones reales disponibles combinando `/sys/class/power_supply/`, `/sys/class/hwmon/`, `/sys/class/powercap/` (RAPL) y **UPower** (opcional) — carga, autonomía, Wh/Ah, umbrales inicio/fin de carga, gráfica de consumo en Watts, dominios de potencia, salud/desgaste, ciclos, perfil ACPI, `charge_type`, voltaje, corriente, $T_{BAT}$, $T_{JUNC}$, USB-C PD y periféricos Bluetooth/HID.
* **Gestión de procesos clara y segura:**
  * Pestañas **`Apps (cgroup)`**, **`Árbol (Parent)`** (jerarquía padre → hijo colapsable) y **`Todos los PIDs`**.
  * **Panel lateral deslizable (`hero.drawer`)** al hacer clic en cualquier fila (0 px ocupados arriba de la tabla): historial CPU del proceso, **Proceso padre (`PPID`) clicable**, comando completo, hilos y disco E/S.
  * **Menú de acciones unificado (`Acciones · ⋯`)** con **Modal de Prioridad (`Nice` `-20..+19`)** y **confirmación obligatoria (`hero.alert_dialog`)** al **Cerrar (`SIGTERM`)**, **Pausar (`SIGSTOP`)** o **Forzar cierre (`SIGKILL`)**, con alerta especial para procesos críticos del sistema (`root` / `Hyprland` / `systemd`).

---

## Estructura del proyecto (Vertical Slices + tests co-localizados)

```text
├── AGENTS.md                  # Guía concisa para agentes de IA (comandos, reglas, invariantes)
├── package.blood              # Manifiesto Blood 0.0.25 + BloodHeroUI v0.2.0 + toml
├── package.lock               # Grafo de dependencias verificado
├── docs/
│   └── design-prototype.html  # Prototipo visual interactivo de referencia
├── packaging/
│   ├── omatop.desktop         # Lanzador de escritorio para Omarchy
│   ├── hyprland.lua           # Regla de ventana flotante (Omarchy 4.0 Quattro)
│   └── hyprland.conf          # Regla de ventana flotante (Omarchy 3.x)
└── src/
    ├── main.blood             # Loop de ventana nativa GPU + efectos de host Linux
    ├── app/                   # Orquestación global: collector, state, demo_fixture, shell, settings_modal, app_tests
    ├── cpu/                   # Slice CPU: collector (/proc/stat, cpufreq), view (hero.area_chart), cpu_tests
    ├── memory/                # Slice Memoria: collector (/proc/meminfo), view, memory_tests
    ├── hardware/              # Slice Hardware: gpu_disk_net (DRM suspend-safe), hwmon (todos los fans/temps), view
    ├── battery/               # Slice Batería/Energía: collector (power_supply/RAPL/UPower), drawer, battery_tests
    ├── processes/             # Slice Procesos: collector (cgroups/árbol), control (kill/renice), table_view, overlays, processes_tests
    └── shared/                # Utilidades compartidas: format, fs_helpers, theme (+ theme_tests), tooltips
```

---

## Requisitos y compilación en Linux / Omarchy (Arch)

### 1. Instalar Blood (`0.0.25`)
```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
blood --version
```

### 2. Dependencias nativas de GUI en Arch / Omarchy
```sh
sudo pacman -S --needed clang lld wayland libxkbcommon freetype2 harfbuzz fontconfig vulkan-icd-loader vulkan-tools
```
Instala **`wgpu-native` v29.0.1.1** ([releases](https://github.com/gfx-rs/wgpu-native/releases/tag/v29.0.1.1)) en `/usr/local/include/webgpu/` y `/usr/local/lib/libwgpu_native.so` (ver [guía de Linux de BloodHeroUI](https://github.com/Porabuild/BloodHeroUI/blob/v0.2.0/docs/platforms.md)).

### 3. Verificar, probar y compilar
```sh
export BLOOD_DB="$HOME/.cache/omatop-blood-store"
blood pkg fetch
blood load .
blood check
blood lint
blood test --engine vm
blood build omatop.main -o omatop
./omatop
```

### 4. Integración con Omarchy / Hyprland
```sh
install -Dm755 omatop ~/.local/bin/omatop
install -Dm644 packaging/omatop.desktop ~/.local/share/applications/omatop.desktop
```
Copia la regla de ventana flotante desde `packaging/hyprland.lua` (Omarchy 4.0) o `packaging/hyprland.conf` (Omarchy 3.x).

---

## Prototipo visual interactivo

Puedes abrir [docs/design-prototype.html](docs/design-prototype.html) directamente en cualquier navegador para explorar el diseño, los tooltips, los temas de Omarchy, los drawers de Proceso y Batería, la vista en Árbol y los modales sin compilar nada.
