
#!/usr/bin/env bash
set -Eeuo pipefail

export DISPLAY=:99
export PORT="${PORT:-10000}"

echo "Starting virtual display..."
Xvfb "$DISPLAY" -screen 0 1280x850x24 -ac +extension GLX &
XVFB_PID=$!
sleep 2

echo "Starting XFCE desktop..."
xfce4-session &
XFCE_PID=$!

echo "Starting VNC server..."
VNC_PASSWORD="${VNC_PASSWORD:-demo-change-me}"
x11vnc -storepasswd "$VNC_PASSWORD" /tmp/vncpasswd >/dev/null 2>&1

x11vnc -display "$DISPLAY" \
  -rfbport 5900 \
  -localhost \
  -rfbauth /tmp/vncpasswd \
  -forever -shared -noxdamage &
VNC_PID=$!

echo "Starting noVNC web gateway on port $PORT..."
websockify --web=/usr/share/novnc/ --host=0.0.0.0 "$PORT" localhost:5900 &
WEBSOCKIFY_PID=$!

echo "Waiting for web gateway..."
for i in {1..30}; do
    if ! kill -0 "$WEBSOCKIFY_PID" 2>/dev/null; then
        echo "ERROR: websockify exited unexpectedly"
        exit 1
    fi

    if python3 -c "import socket; s=socket.socket(); s.settimeout(1); s.connect(('127.0.0.1', int('$PORT'))); s.close()" 2>/dev/null; then
        echo "Web gateway is listening on port $PORT"
        break
    fi

    sleep 1
done

echo "Starting Tkinter application..."
cd /app/frontend
python3 main.py &
APP_PID=$!

echo "All services started."

wait -n "$WEBSOCKIFY_PID" "$APP_PID"
echo "A main service exited. Container stopping."
exit 1
