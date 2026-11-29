# qBittorrent Enhanced Edition — Docker image

[English](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/blob/main/README.md) | [简体中文](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/blob/main/README.zh-CN.md)

[![Build and publish Docker image](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/release.yml/badge.svg)](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/release.yml)
[![CI](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/ci.yml/badge.svg)](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/ci.yml)

Headless [qBittorrent Enhanced Edition](https://github.com/c0re100/qBittorrent-Enhanced-Edition)
(`qbittorrent-nox`) Docker image.

- **Compiled from source**: the `qbittorrent-nox` binary is built inside the
  image build from the upstream release tarball, which is verified against a
  pinned SHA-256 checksum. No prebuilt executable is downloaded.
- **Multi-arch**: `linux/amd64` and `linux/arm64`.
- **Debian 13** based (Qt 6.8, libtorrent-rasterbar 2.0.11).
- Runs qBittorrent as `PUID:PGID` through gosu, with WebUI/torrenting ports,
  timezone and volume layout that are easy to customise.

## Quick start

```bash
docker run -d \
  --name qbittorrent-ee \
  -e PUID=1000 \
  -e PGID=1000 \
  -e WEBUI_PORT=8080 \
  -e TORRENTING_PORT=6881 \
  -e TZ=Asia/Shanghai \
  -p 8080:8080 \
  -p 6881:6881 \
  -p 6881:6881/udp \
  -v ./config:/etc/qbittorrent \
  -v ./downloads:/root/downloads \
  -v ./torrents:/root/torrents \
  --restart unless-stopped \
  hades001/qbittorrent-ee:latest
```

Then open <http://localhost:8080>. The initial credentials are printed in the
container log (`docker logs qbittorrent-ee`), or a temporary password is shown
if one has not been set.

### docker compose

```yaml
services:
  qbittorrent:
    image: hades001/qbittorrent-ee:latest
    container_name: qbittorrent-ee
    environment:
      - PUID=1000
      - PGID=1000
      - WEBUI_PORT=8080
      - TORRENTING_PORT=6881
      - TZ=Asia/Shanghai
    ports:
      - "8080:8080"
      - "6881:6881"
      - "6881:6881/udp"
    volumes:
      - ./config:/etc/qbittorrent
      - ./downloads:/root/downloads
      - ./torrents:/root/torrents
    restart: unless-stopped
```

## Configuration

### Environment variables

| Variable | Default | Description |
| --- | --- | --- |
| `PUID` | `1000` | UID that qBittorrent runs as. |
| `PGID` | `1000` | GID that qBittorrent runs as. |
| `WEBUI_PORT` | `8080` | WebUI port. Also passed as `--webui-port` to qBittorrent on startup. |
| `TORRENTING_PORT` | `6881` | Port used for incoming BitTorrent connections (TCP/UDP). Passed as `--torrenting-port` to qBittorrent on startup. |
| `TZ` | `Asia/Shanghai` | Timezone. |
| `CONFIGURATION` | `/etc/qbittorrent` | qBittorrent profile directory. |
| `DOWNLOADS_PATH` | `/root/downloads` | Download directory whose ownership is fixed on startup. |
| `TORRENTS_PATH` | `/root/torrents` | Watched-torrents directory whose ownership is fixed on startup. |
| `HOME` | `/etc/qbittorrent` | Home directory of the qBittorrent process. Needed because gosu would otherwise set `HOME=/` for numeric UIDs, which breaks qBittorrent's cache directory. |
| `SKIP_CHOWN` | `0` | Set to `1` to skip ownership fixes on start (useful with read-only mounts). |
| `CHOWN_RECURSIVE` | `0` | Set to `1` to recursively `chown` the download/torrent directories on start. Only the top-level directory is fixed otherwise, which keeps startup fast on large libraries. |

`DOWNLOADS_PATH` and `TORRENTS_PATH` are the directories whose ownership is
fixed when the container starts. If you mount your data elsewhere, point them
at the corresponding mount points. They were renamed from `DOWNLOADS` and
`TORRENTS`.

### Volumes

| Path | Description |
| --- | --- |
| `/etc/qbittorrent` | Configuration, resume data and logs. Keep this persistent. |
| `/root/downloads` | Default download location. |
| `/root/torrents` | Watch folder for `.torrent` files. |

### Ports

| Port | Description |
| --- | --- |
| `8080` | WebUI (change with `WEBUI_PORT`). |
| `6881/tcp`, `6881/udp` | BitTorrent incoming connections (change with `TORRENTING_PORT`). |

### Legal notice

The container starts qBittorrent with `--confirm-legal-notice` so the legal
notice banner is not printed on every start. Override the command if you want
to see it.

### Healthcheck

The image ships a `HEALTHCHECK` that requests the WebUI login page on
`http://127.0.0.1:${WEBUI_PORT}/`. It is useful with `docker compose` and
orchestrators, but it assumes the WebUI listens on the loopback interface over
plain HTTP. If you bind the WebUI to a specific address or enable HTTPS, disable
or override the check (`docker run --no-healthcheck ...`).

## Image tags

| Tag | Description |
| --- | --- |
| `latest` | Latest published release |
| `5.3.1.10` | Full qBittorrent Enhanced Edition version |
| `5.3.1`, `5.3` | Version aliases that follow patch/minor releases |
| `release-5.3.1.10` | Matches the upstream tag name |

All tags point to the same multi-arch manifest list.

## Building from source

```bash
docker build -t qbittorrent-ee .
```

The default `TAG` and `SOURCE_SHA256` build arguments match the `tag` file.
When building another release, pass both:

```bash
TAG=release-5.3.1.10
SHA=$(curl -fsSL "https://github.com/c0re100/qBittorrent-Enhanced-Edition/archive/refs/tags/${TAG}.tar.gz" | sha256sum | cut -d' ' -f1)
docker build \
  --build-arg TAG="${TAG}" \
  --build-arg SOURCE_SHA256="${SHA}" \
  -t qbittorrent-ee:"${TAG#release-}" .
```

## Maintenance

- `.github/workflows/release.yml` — builds native `amd64` and `arm64` images,
  smoke-tests both, scans the amd64 image with Trivy, publishes a single
  multi-arch manifest and attests its provenance.
- `.github/workflows/ci.yml` — runs hadolint/actionlint and a build smoke test
  on pull requests.
- `.github/workflows/update-upstream.yml` — polls upstream every hour, commits
  the version bump (`tag` plus the `TAG`/`SOURCE_SHA256` build args) directly to
  `main`, and dispatches the release workflow. No pull request or manual merge
  is needed.
- `.github/dependabot.yml` — keeps GitHub Actions up to date.

The update workflow pushes with the repository's `GITHUB_TOKEN` and dispatches
the release workflow explicitly, because pushes made with `GITHUB_TOKEN` do not
trigger `push` workflows. If `main` has branch protection, allow GitHub Actions
to push to it.

The Debian base image intentionally uses the floating `debian:13-slim` tag and
is not tracked separately: rebuilds only happen when an upstream release is
published (or manually), and each rebuild picks up the latest Debian 13
packages. The per-platform builds disable buildx attestations because they
would turn the per-arch digest into an index digest and break the manifest
merge; provenance for the final multi-arch image is attested by the `merge` job
instead, and an SBOM (CycloneDX) is uploaded with each release.

## License

qBittorrent Enhanced Edition is licensed under GPL-2.0-or-later. This
repository's packaging files are released under the same license; see
[LICENSE](LICENSE).
