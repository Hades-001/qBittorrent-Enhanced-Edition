# syntax=docker/dockerfile:1

# qBittorrent Enhanced Edition is compiled from source in the builder stage,
# so no prebuilt qbittorrent-nox binary is downloaded.
#
# Debian 13 ("trixie") ships Qt 6.8, libtorrent-rasterbar 2.0.11, OpenSSL 3.5
# and Boost 1.83, which satisfy qBittorrent 5.x's requirements
# (Qt >= 6.6, libtorrent >= 2.0.10, OpenSSL >= 3.0.2, Boost >= 1.76).
ARG DEBIAN_VERSION=13-slim

FROM debian:${DEBIAN_VERSION} AS builder

ARG DEBIAN_FRONTEND=noninteractive
ARG QBITTORRENT_REPO=c0re100/qBittorrent-Enhanced-Edition
ARG TAG=release-5.3.1.10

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

FROM debian:${DEBIAN_VERSION}

ARG DEBIAN_FRONTEND=noninteractive

LABEL org.opencontainers.image.title="qBittorrent Enhanced Edition" \
      org.opencontainers.image.description="qBittorrent Enhanced Edition (headless) compiled from source" \
      org.opencontainers.image.licenses="GPL-2.0-or-later"

COPY --from=builder /staging/usr/bin/qbittorrent-nox /usr/bin/qbittorrent-nox

# Runtime libraries of the compiled binary (mirrors the Depends of Debian's
# qbittorrent-nox package). libqt6sql6-sqlite provides the QSQLITE driver used
# for resume data; python3 >= 3.13 is required by the bundled search engine.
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
        locales \
        python3 \
        tzdata \
        zlib1g; \
    rm -rf /var/lib/apt/lists/*

WORKDIR /root

RUN set -eux; \
    mkdir -p /etc/qbittorrent /root/downloads /root/torrents

VOLUME ["/etc/qbittorrent"]

ENV TZ=Asia/Shanghai
RUN set -eux; \
    ln -snf "/usr/share/zoneinfo/${TZ}" /etc/localtime; \
    echo "${TZ}" > /etc/timezone; \
    dpkg-reconfigure --frontend noninteractive tzdata

RUN set -eux; \
    sed -i 's/# en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/g' /etc/locale.gen; \
    locale-gen en_US.UTF-8; \
    update-locale LANG=en_US.UTF-8 LANGUAGE=en_US.UTF-8 LC_ALL=en_US.UTF-8
ENV LANG=en_US.UTF-8 LANGUAGE=en_US.UTF-8 LC_ALL=en_US.UTF-8

ENV PUID=1000 PGID=1000
ENV CONFIGURATION=/etc/qbittorrent
ENV DOWNLOADS=/root/downloads
ENV TORRENTS=/root/torrents

COPY docker-entrypoint.sh /bin/entrypoint.sh
RUN chmod a+x /bin/entrypoint.sh
ENTRYPOINT ["/bin/entrypoint.sh"]

ENV WEBUI_PORT=8080

EXPOSE ${WEBUI_PORT}

CMD /usr/bin/qbittorrent-nox \
    --profile=/etc/qbittorrent \
    --webui-port="${WEBUI_PORT}"
