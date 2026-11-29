#!/usr/bin/env bash
set -e
export DISPLAY=:99
export PORT="${PORT:-10000}"
# Start virtual display and lightweight desktop
Xvfb "$DISPLAY" -screen 0 1280x850x24 -ac +extension GLX >/tmp/xvfb.log 2>&1 &
sleep 2
xfce4-session >/tmp/xfce.log 2>&1 &
# Configure VNC password (Render environment variable VNC_PASSWORD recommended)
VNC_PASSWORD="${VNC_PASSWORD:-demo-change-me}"
x11vnc -storepasswd "$VNC_PASSWORD" /tmp/vncpasswd >/dev/null 2>&1
x11vnc -display "$DISPLAY" -rfbport 5900 -localhost -rfbauth /tmp/vncpasswd -forever -shared -noxdamage >/tmp/x11vnc.log 2>&1 &
# Start browser VNC gateway on Render's assigned HTTP port
websockify --web=/usr/share/novnc/ "$PORT" localhost:5900 >/tmp/websockify.log 2>&1 &
# Launch Tkinter UI after desktop is ready
cd /app/frontend
python3 main.py >/tmp/tkapp.log 2>&1 &
APP_PID=$!
wait "$APP_PID"
