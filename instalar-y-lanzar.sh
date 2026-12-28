#!/usr/bin/env bash
# Instala Wine + Vinegar (compatible para lanzar Roblox Studio en Linux)
# y compila el juego Obby Extremo por comandos con Rojo.
# Requiere Ubuntu/Debian con sudo e internet. Sin GPU vale: usa Mesa (llvmpipe).
set -euo pipefail

# 1) Wine del sistema + pantalla virtual Xvfb + Vulkan/OpenGL por software
sudo dpkg --add-architecture i386 || true
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
  wine wine64 xvfb mesa-vulkan-drivers libvulkan1 libegl1 libgl1 \
  libgtk-4-1 libadwaita-1-0 libvulkan-dev gettext libglib2.0-dev-bin \
  imagemagick x11-utils dbus-x11 wget xz-utils unzip
wine --version

# 2) Vinegar 1.9.4 desde código (su tarball es el fuente; descarga su
#    propio Wine "Kombucha" y Roblox Studio en el primer arranque).
#    Parche: Vinegar pide GTK 4.18 y Ubuntu 24.04 trae 4.14; su ventana
#    de arranque solo usa widgets básicos, basta bajar la versión exigida.
mkdir -p ~/.local/bin /tmp/vinegar-build
cd /tmp/vinegar-build
wget -q https://github.com/vinegarhq/vinegar/releases/download/v1.9.4/vinegar-v1.9.4.tar.xz
tar -xJf vinegar-v1.9.4.tar.xz
cd vinegar-v1.9.4
sed -i 's/version="4.18"/version="4.14"/' data/ui/bootstrapper.ui data/ui/manager.ui
sed -i 's/lib="libadwaita" version="1.6"/lib="libadwaita" version="1.5"/' data/ui/manager.ui
PREFIX=$HOME/.local make
PREFIX=$HOME/.local make install

# 3) Rojo (herramienta por comandos para crear juegos de Roblox)
cd /tmp/vinegar-build
wget -q https://github.com/rojo-rbx/rojo/releases/download/v7.8.1/rojo-7.8.1-linux-x86_64.zip
unzip -o -q rojo-7.8.1-linux-x86_64.zip -d rojo
install -m755 rojo/rojo ~/.local/bin/rojo

# 4) Compilar el juego -> juego/ObbyExtremo.rbxlx
cd "$(dirname "$0")/juego"
~/.local/bin/rojo build -o ObbyExtremo.rbxlx

# 5) Lanzar Roblox Studio (Vinegar) en pantalla virtual.
#    La primera vez descarga Wine + Studio + WebView2 (varios minutos).
mkdir -p ~/.local/share/vinegar ~/.config/vinegar
printf '[studio]\nrenderer = "D3D11"\ngamemode = false\ndiscord_rpc = false\n' \
  > ~/.config/vinegar/config.toml
Xvfb :99 -screen 0 1280x800x24 -ac &
sleep 2
export DISPLAY=:99
# Abrir el juego directamente:
~/.local/bin/vinegar run "Z:$(pwd | sed 's|/|\\|g')\ObbyExtremo.rbxlx"
