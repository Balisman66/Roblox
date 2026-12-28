#!/bin/sh
# RobloxInstall.sh — Instala todo para correr Roblox Studio en Linux
# (Wine + Vinegar + Chrome + Rojo) y compila el juego Obby Extremo.
# Compatible con sh (dash/bash), sin dependencias de bash.
#
# Uso con curl (una sola linea):
#   curl -fsSL https://raw.githubusercontent.com/Balisman66/Roblox/main/RobloxInstall.sh | sh
#
# Uso desde un clon del repo:
#   ./RobloxInstall.sh
#
# Variables opcionales:
#   ROBLOX_REPO_URL        URL del repo a clonar si no esta en el directorio actual
#   ROBLOX_HOME            donde clonar (defecto: $HOME/Roblox)
#   ROBLOX_VNC=1           arrancar ademas VNC/noVNC en el puerto 6080
#   ROBLOX_INSTALL_ONLY=1  instalar y configurar, sin abrir Studio al final
#
# Requisitos: Ubuntu/Debian x86_64 con sudo e internet (~2 GB de descargas
# en el primer arranque de Studio). Sin GPU vale: usa Mesa por software.
set -eu
export DEBIAN_FRONTEND=noninteractive

ROBLOX_REPO_URL="${ROBLOX_REPO_URL:-https://github.com/Balisman66/Roblox.git}"
VIN_VER="v1.9.4"
ROJO_VER="v7.8.1"
BUILD_DIR="/tmp/roblox-install"

log() { printf '\n==> %s\n' "$*"; }

# --- Comprobaciones -------------------------------------------------------
[ "$(uname -m)" = "x86_64" ] || { echo "ERROR: se necesita x86_64 (amd64)." >&2; exit 1; }
command -v apt-get >/dev/null || { echo "ERROR: este script es para Ubuntu/Debian (apt-get)." >&2; exit 1; }
sudo -n true 2>/dev/null || echo "Aviso: puede pedir tu contrasena de sudo."

# --- Localizar (o clonar) el repo con el juego ----------------------------
SCRIPT_DIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd || pwd)"
if [ -f "$SCRIPT_DIR/juego/default.project.json" ]; then
  REPO_DIR="$SCRIPT_DIR"
elif [ -f "./juego/default.project.json" ]; then
  REPO_DIR="$(pwd)"
else
  REPO_DIR="${ROBLOX_HOME:-$HOME/Roblox}"
  mkdir -p "$(dirname "$REPO_DIR")"
  if [ -d "$REPO_DIR/.git" ]; then
    log "Actualizando $REPO_DIR"
    git -C "$REPO_DIR" pull --ff-only </dev/null || true
  else
    log "Clonando $ROBLOX_REPO_URL en $REPO_DIR"
    git clone "$ROBLOX_REPO_URL" "$REPO_DIR" </dev/null
  fi
fi
log "Repo del juego: $REPO_DIR"

# --- 1) Paquetes del sistema: Wine, Xvfb, Mesa/Vulkan, GTK, build tools --
log "Instalando Wine y dependencias"
sudo dpkg --add-architecture i386 >/dev/null 2>&1 || true
sudo apt-get update </dev/null
sudo apt-get install -y --no-install-recommends \
  wine wine64 xvfb mesa-vulkan-drivers libvulkan1 libegl1 libgl1 \
  libgtk-4-1 libadwaita-1-0 libvulkan-dev gettext libglib2.0-dev-bin \
  imagemagick x11-utils xdotool x11vnc novnc websockify xclip \
  cabextract fonts-liberation2 wget xz-utils unzip git make g++ \
  pkg-config golang-go </dev/null
wine --version

mkdir -p "$BUILD_DIR" ~/.local/bin

# --- 2) Chrome (lo usa el login de Studio en el navegador) ----------------
if ! command -v google-chrome >/dev/null; then
  log "Instalando Google Chrome"
  wget -q -O "$BUILD_DIR/google-chrome.deb" \
    https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
  sudo apt-get install -y "$BUILD_DIR/google-chrome.deb" </dev/null
fi

# --- 3) Vinegar (bootstrapper de Studio con su propio Wine) ---------------
# Parche GTK: Vinegar 1.9.4 pide GTK 4.18 / libadwaita 1.6; Ubuntu 24.04
# trae GTK 4.14 / Adw 1.5 y su ventana de arranque solo usa widgets basicos.
if [ ! -x ~/.local/bin/vinegar ]; then
  log "Compilando Vinegar $VIN_VER (con parche GTK 4.14)"
  cd "$BUILD_DIR"
  wget -q "https://github.com/vinegarhq/vinegar/releases/download/${VIN_VER}/vinegar-${VIN_VER}.tar.xz"
  tar -xJf "vinegar-${VIN_VER}.tar.xz"
  cd "vinegar-${VIN_VER}"
  sed -i 's/version="4.18"/version="4.14"/' data/ui/bootstrapper.ui data/ui/manager.ui
  sed -i 's/lib="libadwaita" version="1.6"/lib="libadwaita" version="1.5"/' data/ui/manager.ui
  PREFIX="$HOME/.local" make </dev/null
  PREFIX="$HOME/.local" make install </dev/null
fi
~/.local/bin/vinegar --help >/dev/null 2>&1 || true

# --- 4) Rojo (crear juegos de Roblox por comandos) ------------------------
if [ ! -x ~/.local/bin/rojo ]; then
  log "Instalando Rojo $ROJO_VER"
  cd "$BUILD_DIR"
  wget -q "https://github.com/rojo-rbx/rojo/releases/download/${ROJO_VER}/rojo-${ROJO_VER#v}-linux-x86_64.zip"
  unzip -o -q "rojo-${ROJO_VER#v}-linux-x86_64.zip" -d rojo
  install -m755 rojo/rojo ~/.local/bin/rojo
fi

# --- 5) Compilar el juego ---------------------------------------------------
log "Compilando Obby Extremo"
(cd "$REPO_DIR/juego" && ~/.local/bin/rojo build -o ObbyExtremo.rbxlx)
PLACE_WIN="Z:$(printf '%s' "$REPO_DIR/juego" | sed 's|/|\\|g')\\ObbyExtremo.rbxlx"

# --- 6) Configuracion de Vinegar y asociaciones -----------------------------
mkdir -p ~/.local/share/vinegar ~/.config/vinegar ~/.xdg-runtime
chmod 700 ~/.xdg-runtime
printf '[studio]\nrenderer = "D3D11"\ngamemode = false\ndiscord_rpc = false\n' \
  > ~/.config/vinegar/config.toml
if command -v gio >/dev/null; then
  gio mime x-scheme-handler/roblox-studio-auth org.vinegarhq.Vinegar.desktop >/dev/null 2>&1 || true
  gio mime x-scheme-handler/http google-chrome.desktop >/dev/null 2>&1 || true
  gio mime x-scheme-handler/https google-chrome.desktop >/dev/null 2>&1 || true
fi

if [ "${ROBLOX_INSTALL_ONLY:-0}" = "1" ]; then
  log "Instalacion completa (ROBLOX_INSTALL_ONLY=1). Studio no se abre."
  echo "Para iniciarlo:  \$DISPLAY=... vinegar run \"$PLACE_WIN\""
  exit 0
fi

# --- 7) Pantalla (real o virtual) y VNC opcional ----------------------------
if [ -z "${DISPLAY:-}" ]; then
  log "Sin DISPLAY: arrancando Xvfb en :99"
  Xvfb :99 -screen 0 1280x800x24 -ac > "$BUILD_DIR/xvfb.log" 2>&1 &
  export DISPLAY=:99
  sleep 2
fi
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-$HOME/.xdg-runtime}"

if [ "${ROBLOX_VNC:-0}" = "1" ]; then
  log "Arrancando VNC (noVNC) en el puerto 6080"
  VP="$(python3 -c "import secrets,string;print(''.join(secrets.choice(string.ascii_letters+string.digits) for _ in range(12)))")"
  printf '%s\n%s\n' "$VP" "$VP" | x11vnc -storepasswd -f "$BUILD_DIR/.vncpasswd" >/dev/null 2>&1
  x11vnc -display "$DISPLAY" -rfbport 5900 -passwdfile "$BUILD_DIR/.vncpasswd" \
    -forever -shared -bg -o "$BUILD_DIR/x11vnc.log"
  nohup websockify --web=/usr/share/novnc/ 6080 127.0.0.1:5900 > "$BUILD_DIR/websockify.log" 2>&1 &
  echo "VNC listo: puerto 6080 redirigido, contrasena: $VP"
fi

# --- 8) Lanzar Roblox Studio con el juego -----------------------------------
cat <<EOF

==> Todo instalado. Lanzando Roblox Studio con ObbyExtremo.rbxlx...
    La primera vez descarga Wine + Studio + WebView2 (varios minutos).
    En la pantalla de login pulsa "Sign in": se abre Chrome; inicia
    sesion alli y pulsa "Open Vinegar" para volver a Studio.
    Para publicar: File > Publish As > Create new experience.

EOF
exec ~/.local/bin/vinegar run "$PLACE_WIN"
