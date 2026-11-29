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
- 通过 gosu 以 `PUID:PGID` 运行 qBittorrent，WebUI 端口、时区和目录布局均可自定义。

## 快速开始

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
      - TZ=Asia/Shanghai
    ports:
      - "8080:8080"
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
| `TZ` | `Asia/Shanghai` | 时区。 |
| `CONFIGURATION` | `/etc/qbittorrent` | qBittorrent 配置目录。 |
| `DOWNLOADS` | `/root/downloads` | 默认下载目录。 |
| `TORRENTS` | `/root/torrents` | 种子监视目录。 |
| `HOME` | `/etc/qbittorrent` | qBittorrent 进程的家目录。gosu 对纯数字 UID 会将 `HOME` 设为 `/`，导致 qBittorrent 无法创建缓存目录，因此需要显式指定。 |
| `SKIP_CHOWN` | `0` | 设为 `1` 可跳过启动时的属主修复（适用于只读挂载）。 |
| `CHOWN_RECURSIVE` | `0` | 设为 `1` 时，启动时递归修改下载/种子目录的属主；默认只修改顶层目录，避免大型媒体库拖慢启动。 |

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

### 法律声明

容器启动时会带上 `--confirm-legal-notice`，因此每次启动不会再打印法律声明横幅。
如需查看该声明，请覆盖启动命令。

### 健康检查

镜像内置 `HEALTHCHECK`，会请求 `http://127.0.0.1:${WEBUI_PORT}/` 的 WebUI 登录页。
它适用于 `docker compose` 和容器编排，但前提是 WebUI 通过明文 HTTP 监听回环地址。
如果将 WebUI 绑定到特定地址或启用 HTTPS，请禁用或覆盖该检查
（`docker run --no-healthcheck ...`）。

### 升级

- **从 4.5.x 镜像升级**（例如 `release-4.5.0.10`）：这是 qBittorrent 的大版本升级
  （4.5 → 5.3）。升级前请备份 `/etc/qbittorrent`，并让 qBittorrent 在首次启动时
  迁移设置和续传数据。若迁移失败，请使用空配置目录重新开始。
- 不再构建 **armv7** 镜像。32 位 ARM 用户需继续使用旧标签。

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
- `.github/workflows/update-upstream.yml` — 每周检查上游新版本，并创建 PR 更新 `tag`
  以及 `TAG`/`SOURCE_SHA256` 构建参数。
- `.github/dependabot.yml` — 保持 GitHub Actions 和 Debian 基础镜像更新。

每周更新工作流使用仓库的 `GITHUB_TOKEN` 创建 Pull Request；需要开启
**Settings → Actions → General → Allow GitHub Actions to create and approve pull requests**。

Debian 基础镜像在 `Dockerfile` 中通过 digest 固定以保证可复现构建，Dependabot 会提交更新。
平台构建禁用了 buildx 证明（attestation），因为这会将各架构的 digest 变成 index digest
并破坏 manifest 合并；最终多架构镜像的 provenance 由 `merge` job 生成，
每次发布还会上传 CycloneDX SBOM。

## 许可证

qBittorrent Enhanced Edition 使用 GPL-2.0-or-later 许可。本仓库的打包文件同样以该许可发布；
详见 [LICENSE](LICENSE)。
