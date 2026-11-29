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
- Runs qBittorrent as `PUID:PGID` through gosu, with a WebUI port, timezone
  and volume layout that are easy to customise.

## Quick start

```bash
docker run -d \
  --name qbittorrent-ee \
  -e PUID=1000 \
  -e PGID=1000 \
  -e WEBUI_PORT=8080 \
  -e TZ=Asia/Shanghai \
  -p 8080:8080 \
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
      - TZ=Asia/Shanghai
    ports:
      - "8080:8080"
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
| `TZ` | `Asia/Shanghai` | Timezone. |
| `CONFIGURATION` | `/etc/qbittorrent` | qBittorrent profile directory. |
| `DOWNLOADS` | `/root/downloads` | Default download directory. |
| `TORRENTS` | `/root/torrents` | Watched-torrents directory. |
| `HOME` | `/etc/qbittorrent` | Home directory of the qBittorrent process. Needed because gosu would otherwise set `HOME=/` for numeric UIDs, which breaks qBittorrent's cache directory. |
| `SKIP_CHOWN` | `0` | Set to `1` to skip ownership fixes on start (useful with read-only mounts). |
| `CHOWN_RECURSIVE` | `0` | Set to `1` to recursively `chown` the download/torrent directories on start. Only the top-level directory is fixed otherwise, which keeps startup fast on large libraries. |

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

### Upgrading

- **From the 4.5.x images** (for example `release-4.5.0.10`): this is a major
  qBittorrent upgrade (4.5 → 5.3). Back up `/etc/qbittorrent` before upgrading
  and let qBittorrent migrate the settings and resume data on first start. If
  the migration fails, start with an empty configuration directory.
- **armv7** images are no longer built. Users on 32-bit ARM must stay on an
  older tag.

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
- `.github/workflows/update-upstream.yml` — checks for a new upstream release
  every week and opens a PR that updates `tag` plus the `TAG`/`SOURCE_SHA256`
  build args.
- `.github/dependabot.yml` — keeps GitHub Actions and the Debian base image
  up to date.

The weekly update workflow opens pull requests with the repository's
`GITHUB_TOKEN`; enable **Settings → Actions → General → Allow GitHub Actions to
create and approve pull requests** for it to work.

The Debian base image is pinned by digest in the `Dockerfile` for reproducible
builds; Dependabot proposes updates. The per-platform builds disable buildx
attestations because they would turn the per-arch digest into an index digest
and break the manifest merge; provenance for the final multi-arch image is
attested by the `merge` job instead, and an SBOM (CycloneDX) is uploaded with
each release.

## License

qBittorrent Enhanced Edition is licensed under GPL-2.0-or-later. This
repository's packaging files are released under the same license; see
[LICENSE](LICENSE).
