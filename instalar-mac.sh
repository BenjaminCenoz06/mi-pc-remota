#!/bin/bash
# Crea la app "Mi PC" en la MacBook. Uso: bash instalar-mac.sh
set -eu

MOON="/Applications/Moonlight.app/Contents/MacOS/Moonlight"
CONF="$HOME/.mi-pc.conf"

BREW=""
for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  if [ -x "$b" ]; then BREW="$b"; break; fi
done

need() { # ruta de la app, paquete de Homebrew, pagina oficial
  if [ -d "$1" ]; then return 0; fi
  if [ -n "$BREW" ]; then
    "$BREW" install --cask "$2"
  else
    echo "Descarga e instala esta app y vuelve a ejecutar el script: $3"
    open "$3"
    MISSING=1
  fi
}
MISSING=0
need /Applications/Moonlight.app moonlight https://github.com/moonlight-stream/moonlight-qt/releases/latest
need /Applications/Tailscale.app tailscale-app https://tailscale.com/download/mac
if [ "$MISSING" = 1 ]; then exit 1; fi

open -a Tailscale
echo "Inicia sesion en Tailscale con la MISMA cuenta que en la PC."
read -r -p "IP que mostro la PC (100.x.x.x): " PC_IP
if ! [[ "$PC_IP" =~ ^100\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
  echo "Esa IP no tiene la forma 100.x.x.x"; exit 1
fi
if ! ping -c 3 -t 10 "$PC_IP" >/dev/null 2>&1; then
  echo "Aviso: la PC no respondio al ping. Revisa que Tailscale este conectado en las dos."
fi

cat > "$CONF" <<EOF
# Configuracion de "Mi PC". Calidad en Kbps (20000 = 20 Mbps).
PC_IP=$PC_IP
CALIDAD_CASA=40000
CALIDAD_FUERA=15000
CALIDAD_LEJOS=8000
FPS=60
EOF

# --- App "Mi PC" ---
APP="$HOME/Applications/Mi PC.app"
mkdir -p "$APP/Contents/MacOS"
cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Mi PC</string>
  <key>CFBundleIdentifier</key><string>local.mi-pc</string>
  <key>CFBundleExecutable</key><string>mi-pc</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>1</string>
</dict></plist>
EOF
cat > "$APP/Contents/MacOS/mi-pc" <<'EOF'
#!/bin/bash
MOON="/Applications/Moonlight.app/Contents/MacOS/Moonlight"
. "$HOME/.mi-pc.conf"
open -g -a Tailscale

# Espera a que haya conexion y mide la mejor latencia en milisegundos
RTT=""
for _ in 1 2 3 4 5; do
  RTT=$(ping -c 5 -i 0.2 -t 4 "$PC_IP" 2>/dev/null | awk -F'[=/ ]+' '/min\/avg/ {for(i=1;i<=NF;i++) if($i ~ /^[0-9.]+$/){print int($i); exit}}')
  [ -n "$RTT" ] && break
  sleep 1
done
if [ -z "$RTT" ]; then
  osascript -e 'display alert "No encuentro tu PC" message "Revisa que la PC este encendida y que Tailscale este conectado en las dos."'
  exit 1
fi

if   [ "$RTT" -lt 10 ]; then BITRATE=$CALIDAD_CASA
elif [ "$RTT" -lt 60 ]; then BITRATE=$CALIDAD_FUERA
else                         BITRATE=$CALIDAD_LEJOS
fi

exec "$MOON" stream "$PC_IP" "Desktop" \
  --1080 --fps "$FPS" --bitrate "$BITRATE" \
  --video-codec HEVC --video-decoder hardware \
  --display-mode fullscreen --capture-system-keys always \
  --absolute-mouse --frame-pacing --vsync --keep-awake \
  --no-game-optimization --no-audio-on-host
EOF
chmod +x "$APP/Contents/MacOS/mi-pc"

# --- Emparejar una sola vez ---
PIN=$(printf '%04d' $((RANDOM % 10000)))
echo
echo "En la PC abre https://localhost:47990, entra en la seccion PIN y escribe: $PIN"
echo "Cuando Moonlight confirme, cierralo."
"$MOON" pair "$PC_IP" --pin "$PIN" || true

echo "Listo. Abre \"Mi PC\" desde la carpeta Aplicaciones de tu usuario."
open "$HOME/Applications"
