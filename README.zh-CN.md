# qBittorrent Enhanced Edition — Docker 镜像

[English](README.md) | [简体中文](README.zh-CN.md)

[![构建并发布 Docker 镜像](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/release.yml/badge.svg)](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/release.yml)
[![CI](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/ci.yml/badge.svg)](https://github.com/Hades-001/qBittorrent-Enhanced-Edition/actions/workflows/ci.yml)

[qBittorrent Enhanced Edition](https://github.com/c0re100/qBittorrent-Enhanced-Edition)
无图形界面版本（`qbittorrent-nox`）的 Docker 镜像。

- **从源码编译**：`qbittorrent-nox` 在镜像构建阶段由上游发布包编译而成，
  并用固定的 SHA-256 校验值校验源码包，不下载任何预编译可执行文件。
- **多架构**：`linux/amd64` 和 `linux/arm64`。
- 基于 **Debian 13**（Qt 6.8、libtorrent-rasterbar 2.0.11）。
- 通过 gosu 以 `PUID:PGID` 运行 qBittorrent，WebUI 端口、BT 监听端口、时区和目录布局均可自定义。

## 快速开始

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

然后打开 <http://localhost:8080>。初始凭据会打印在容器日志中
（`docker logs qbittorrent-ee`）；如果还没有设置密码，日志中会显示一个临时密码。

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

## 配置

### 环境变量

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `PUID` | `1000` | qBittorrent 运行所使用的 UID。 |
| `PGID` | `1000` | qBittorrent 运行所使用的 GID。 |
| `WEBUI_PORT` | `8080` | WebUI 端口。启动时同时作为 `--webui-port` 传给 qBittorrent。 |
| `TORRENTING_PORT` | `6881` | BitTorrent 传入连接使用的端口（TCP/UDP）。启动时同时作为 `--torrenting-port` 传给 qBittorrent。 |
| `TZ` | `Asia/Shanghai` | 时区。 |
| `CONFIGURATION` | `/etc/qbittorrent` | qBittorrent 配置目录。 |
| `DOWNLOADS_PATH` | `/root/downloads` | 下载目录，容器启动时会修正其属主。 |
| `TORRENTS_PATH` | `/root/torrents` | 种子监视目录，容器启动时会修正其属主。 |
| `HOME` | `/etc/qbittorrent` | qBittorrent 进程的家目录。gosu 对纯数字 UID 会将 `HOME` 设为 `/`，导致 qBittorrent 无法创建缓存目录，因此需要显式指定。 |
| `SKIP_CHOWN` | `0` | 设为 `1` 可跳过启动时的属主修复（适用于只读挂载）。 |
| `CHOWN_RECURSIVE` | `0` | 设为 `1` 时，启动时递归修改下载/种子目录的属主；默认只修改顶层目录，避免大型媒体库拖慢启动。 |

`DOWNLOADS_PATH` 和 `TORRENTS_PATH` 是容器启动时修正属主的目录。如果你的数据挂载在其他
路径，请把这两个变量指向对应的挂载点。它们由原来的 `DOWNLOADS` 和 `TORRENTS` 重命名而来。

### 卷

| 路径 | 说明 |
| --- | --- |
| `/etc/qbittorrent` | 配置、续传数据和日志。请持久化保存。 |
| `/root/downloads` | 默认下载位置。 |
| `/root/torrents` | `.torrent` 文件监视目录。 |

### 端口

| 端口 | 说明 |
| --- | --- |
| `8080` | WebUI（可通过 `WEBUI_PORT` 修改）。 |
| `6881/tcp`、`6881/udp` | BitTorrent 传入连接（可通过 `TORRENTING_PORT` 修改）。 |

### 法律声明

容器启动时会带上 `--confirm-legal-notice`，因此每次启动不会再打印法律声明横幅。
如需查看该声明，请覆盖启动命令。

### 健康检查

镜像内置 `HEALTHCHECK`，会请求 `http://127.0.0.1:${WEBUI_PORT}/` 的 WebUI 登录页。
它适用于 `docker compose` 和容器编排，但前提是 WebUI 通过明文 HTTP 监听回环地址。
如果将 WebUI 绑定到特定地址或启用 HTTPS，请禁用或覆盖该检查
（`docker run --no-healthcheck ...`）。

## 镜像标签

| 标签 | 说明 |
| --- | --- |
| `latest` | 最新发布版本 |
| `5.3.1.10` | 完整的 qBittorrent Enhanced Edition 版本号 |
| `5.3.1`、`5.3` | 跟随补丁/次版本更新的版本别名 |
| `release-5.3.1.10` | 与上游标签名一致 |

所有标签都指向同一个多架构 manifest list。

## 从源码构建

```bash
docker build -t qbittorrent-ee .
```

默认的 `TAG` 和 `SOURCE_SHA256` 构建参数与 `tag` 文件一致。
构建其他版本时需同时传入两者：

```bash
TAG=release-5.3.1.10
SHA=$(curl -fsSL "https://github.com/c0re100/qBittorrent-Enhanced-Edition/archive/refs/tags/${TAG}.tar.gz" | sha256sum | cut -d' ' -f1)
docker build \
  --build-arg TAG="${TAG}" \
  --build-arg SOURCE_SHA256="${SHA}" \
  -t qbittorrent-ee:"${TAG#release-}" .
```

## 维护

- `.github/workflows/release.yml` — 构建原生 `amd64` 和 `arm64` 镜像，对两者做冒烟测试，
  使用 Trivy 扫描 amd64 镜像，发布单个多架构 manifest 并为其生成来源证明（provenance）。
- `.github/workflows/ci.yml` — 在 Pull Request 上运行 hadolint/actionlint 和构建冒烟测试。
- `.github/workflows/update-upstream.yml` — 每小时轮询上游，发现新版本后直接把版本更新
  （`tag` 以及 `TAG`/`SOURCE_SHA256` 构建参数）提交到 `main`，并显式触发发布工作流，
  无需 PR 或手动合并。
- `.github/dependabot.yml` — 保持 GitHub Actions 更新。

更新工作流使用仓库的 `GITHUB_TOKEN` 推送，并显式派发发布工作流（使用 `GITHUB_TOKEN`
产生的 push 不会触发 `push` 工作流）。如果 `main` 启用了分支保护，需要允许 GitHub Actions
向其推送。

Debian 基础镜像刻意使用浮动的 `debian:13-slim` 标签，不单独追踪更新：只有上游发布新版本
（或手动触发）时才会重新构建，每次构建会使用最新的 Debian 13 软件包。
平台构建禁用了 buildx 证明（attestation），因为这会将各架构的 digest 变成 index digest
并破坏 manifest 合并；最终多架构镜像的 provenance 由 `merge` job 生成，
每次发布还会上传 CycloneDX SBOM。

## 许可证

qBittorrent Enhanced Edition 使用 GPL-2.0-or-later 许可。本仓库的打包文件同样以该许可发布；
详见 [LICENSE](LICENSE)。
