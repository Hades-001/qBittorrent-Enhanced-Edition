# syntax=docker/dockerfile:1

# qBittorrent Enhanced Edition is compiled from source in the builder stage;
# no prebuilt qbittorrent-nox binary is downloaded.
#
# Debian 13 ("trixie") ships Qt 6.8, libtorrent-rasterbar 2.0.11, OpenSSL 3.5
# and Boost 1.83, which satisfy qBittorrent 5.x's requirements
# (Qt >= 6.6, libtorrent >= 2.0.10, OpenSSL >= 3.0.2, Boost >= 1.76).
#
# The base image deliberately follows the floating debian:13-slim tag: rebuilds
# are triggered by upstream qBittorrent Enhanced Edition releases, and each
# rebuild picks up the latest Debian 13 packages. Debian updates are not
# tracked separately.
FROM debian:13-slim AS builder

ARG DEBIAN_FRONTEND=noninteractive
ARG QBITTORRENT_REPO=c0re100/qBittorrent-Enhanced-Edition
# TAG / SOURCE_SHA256 are kept in sync with the "tag" file by
# .github/workflows/update-upstream.yml.
ARG TAG=release-5.3.1.10
ARG SOURCE_SHA256=7eb7778f013a38bdc4fe21f000556d5f92138a1c157a1b8c4c7e46c2f1261458

# Build dependencies (a subset of Debian's Build-Depends for qbittorrent-nox,
# which is built with -DGUI=OFF; Qt6 SVG/XKB and systemd-dev are GUI-only).
#   - qt6-base-private-dev: <QtCore/private/qtcore-config_p.h>
#   - qt6-tools-dev:        Qt6::LinguistTools (qt_add_translation/lrelease)
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        cmake \
        curl \
        libboost-dev \
        libssl-dev \
        libtorrent-rasterbar-dev \
        ninja-build \
        pkg-config \
        qt6-base-dev \
        qt6-base-private-dev \
        qt6-tools-dev \
        zlib1g-dev; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /usr/src/qbittorrent

RUN set -eux; \
    curl -fsSL --retry 3 --retry-delay 5 \
        "https://github.com/${QBITTORRENT_REPO}/archive/refs/tags/${TAG}.tar.gz" \
        -o /tmp/qbittorrent.tar.gz; \
    echo "${SOURCE_SHA256}  /tmp/qbittorrent.tar.gz" > /tmp/qbittorrent.sha256; \
    sha256sum -c /tmp/qbittorrent.sha256; \
    tar -xzf /tmp/qbittorrent.tar.gz --strip-components=1; \
    rm -f /tmp/qbittorrent.tar.gz

RUN set -eux; \
    cmake -S . -B build -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr \
        -DGUI=OFF \
        -DWEBUI=ON \
        -DPLUGINS=ON; \
    cmake --build build --parallel "$(nproc)"; \
    DESTDIR=/staging cmake --install build

FROM debian:13-slim

ARG DEBIAN_FRONTEND=noninteractive

LABEL org.opencontainers.image.title="qBittorrent Enhanced Edition" \
      org.opencontainers.image.description="qBittorrent Enhanced Edition (headless) compiled from source" \
      org.opencontainers.image.licenses="GPL-2.0-or-later"

COPY --from=builder /staging/usr/bin/qbittorrent-nox /usr/bin/qbittorrent-nox

# Runtime libraries of the compiled binary (mirrors the Depends of Debian's
# qbittorrent-nox package). libqt6sql6-sqlite provides the QSQLITE driver used
# for resume data; python3 >= 3.13 is required by the bundled search engine.
# C.UTF-8 is built into glibc, so the "locales" package is not needed.
ENV TZ=Asia/Shanghai \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        gosu \
        libqt6core6t64 \
        libqt6network6 \
        libqt6sql6 \
        libqt6sql6-sqlite \
        libqt6xml6 \
        libssl3t64 \
        libtorrent-rasterbar2.0t64 \
        python3 \
        tzdata \
        zlib1g; \
    rm -rf /var/lib/apt/lists/*; \
    mkdir -p /etc/qbittorrent /root/downloads /root/torrents; \
    ln -snf "/usr/share/zoneinfo/${TZ}" /etc/localtime; \
    echo "${TZ}" > /etc/timezone

WORKDIR /root

VOLUME ["/etc/qbittorrent"]

ENV PUID=1000 \
    PGID=1000 \
    CONFIGURATION=/etc/qbittorrent \
    DOWNLOADS_PATH=/root/downloads \
    TORRENTS_PATH=/root/torrents \
    WEBUI_PORT=8080 \
    TORRENTING_PORT=6881 \
    HOME=/etc/qbittorrent

COPY --chmod=755 docker-entrypoint.sh /bin/entrypoint.sh
COPY --chmod=755 docker-healthcheck.py /usr/local/bin/healthcheck.py
ENTRYPOINT ["/bin/entrypoint.sh"]

EXPOSE ${WEBUI_PORT} ${TORRENTING_PORT}/tcp ${TORRENTING_PORT}/udp

# The WebUI answers on "/" once it is ready (401 until authenticated), and
# python3 is already installed. Override or disable the check if the WebUI is
# bound to a non-loopback address or served over HTTPS.
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
    CMD ["python3", "/usr/local/bin/healthcheck.py"]

# "exec" makes qBittorrent replace the shell so it becomes PID 1 and receives
# SIGTERM from `docker stop` directly. --confirm-legal-notice suppresses the
# legal notice banner on every start.
CMD exec /usr/bin/qbittorrent-nox \
    --profile=/etc/qbittorrent \
    --webui-port="${WEBUI_PORT}" \
    --torrenting-port="${TORRENTING_PORT}" \
    --confirm-legal-notice
