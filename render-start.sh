#!/usr/bin/env bash
set -Eeuo pipefail

export DISPLAY=:99
export PORT="${PORT:-10000}"

echo "Starting Xvfb..."
Xvfb "$DISPLAY" -screen 0 1280x850x24 -ac -nolisten tcp >/tmp/xvfb.log 2>&1 &
XVFB_PID=$!

echo "Waiting for virtual display..."
for i in {1..30}; do
    if xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
        echo "X display is ready: $DISPLAY"
        break
    fi

    if ! kill -0 "$XVFB_PID" 2>/dev/null; then
        echo "ERROR: Xvfb failed"
        cat /tmp/xvfb.log
        exit 1
    fi

    sleep 1
done

if ! xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
    echo "ERROR: X display did not become ready"
    cat /tmp/xvfb.log
    exit 1
fi

echo "Starting XFCE..."
dbus-launch --exit-with-session xfce4-session >/tmp/xfce.log 2>&1 &

echo "Starting VNC..."
VNC_PASSWORD="${VNC_PASSWORD:-demo-change-me}"
x11vnc -storepasswd "$VNC_PASSWORD" /tmp/vncpasswd >/dev/null 2>&1

x11vnc \
    -display "$DISPLAY" \
    -auth /dev/null \
    -rfbport 5900 \
    -localhost \
    -rfbauth /tmp/vncpasswd \
    -forever \
    -shared \
    -noxdamage \
    >/tmp/x11vnc.log 2>&1 &

VNC_PID=$!

echo "Starting noVNC gateway on port $PORT..."
websockify --web=/usr/share/novnc/ "$PORT" localhost:5900 >/tmp/websockify.log 2>&1 &
WEBSOCKIFY_PID=$!

echo "Waiting for web gateway..."
for i in {1..30}; do
    if ! kill -0 "$WEBSOCKIFY_PID" 2>/dev/null; then
        echo "ERROR: websockify exited"
        cat /tmp/websockify.log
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
python3 main.py >/tmp/tkapp.log 2>&1 &
APP_PID=$!

echo "Deployment startup complete."

wait -n "$WEBSOCKIFY_PID" "$APP_PID"
echo "A main process exited. Container stopping."
exit 1