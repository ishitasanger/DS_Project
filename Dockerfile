FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV DISPLAY=:99

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip python3-tk python3-dev g++ gcc make \
    xvfb xfce4 xfce4-session dbus-x11 x11vnc novnc websockify \
    fonts-dejavu-core ca-certificates x11-utils \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY backend ./backend
COPY frontend ./frontend

RUN python3 -m pip install --no-cache-dir numpy matplotlib pillow

RUN cd frontend && g++ -O2 -std=c++17 -o cpp_bridge cpp_bridge.cpp \
    ../backend/m1_core.cpp ../backend/m2_engine.cpp ../backend/m4_compaction.cpp \
    -I../backend

COPY render-start.sh /app/render-start.sh

RUN chmod +x /app/render-start.sh

ENV PORT=10000

EXPOSE 10000

CMD ["bash", "/app/render-start.sh"]