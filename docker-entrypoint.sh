#!/bin/sh

set -eu

# Fix ownership of a path without ever failing the container start: read-only
# mounts are legitimate and qBittorrent may still be able to write elsewhere.
chown_path() {
    path="$1"
    recursive="$2"

    [ -e "${path}" ] || return 0

    if [ "${recursive}" = '1' ]; then
        chown -R "${PUID}:${PGID}" "${path}" 2>/dev/null || \
            echo "warning: could not recursively chown ${path}" >&2
    else
        chown "${PUID}:${PGID}" "${path}" 2>/dev/null || \
            echo "warning: could not chown ${path}" >&2
    fi
}

if [ "$(id -u)" = '0' ]; then
    if [ "${SKIP_CHOWN:-0}" != '1' ]; then
        # The config directory is small, so it is always fixed recursively.
        # Download directories can contain terabytes of data, so only their
        # top-level entry is fixed unless CHOWN_RECURSIVE=1 is set.
        chown_path "${CONFIGURATION}" 1
        chown_path "${DOWNLOADS}" "${CHOWN_RECURSIVE:-0}"
        chown_path "${TORRENTS}" "${CHOWN_RECURSIVE:-0}"
    fi

    exec gosu "${PUID}:${PGID}" "$@"
fi

exec "$@"
