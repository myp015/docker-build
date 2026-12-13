# docker-build

自用 Docker 镜像合集：每个子项目都是「源码 + Dockerfile + GitHub Actions」，改动推送后自动构建并发布到 Docker Hub 的 `nobody114` 命名空间，默认 `linux/amd64` + `linux/arm64` 双架构。

## 项目一览

| 项目 | 用途 | 容器端口 | 镜像 |
|---|---|---|---|
| [DockerPilot](DockerPilot/) | Docker 可视化管理平台（镜像拉取/导入、项目编排、批量执行、容器管理） | `20250` | `nobody114/dockerpilot` |
| [DockerTarUpdater](DockerTarUpdater/) | 从自定义 URL 下载 tar 镜像，自动重建并升级运行中的容器 | `3006` | `nobody114/dockertarupdater` |
| [nginx-fancyindex](nginx-fancyindex/) | 带 fancyindex 主题的 nginx 文件列表站（已汉化、图标优化、开 CORS） | `80` | `nobody114/nginx-fancyindex` |
| [qBittorrent](qBittorrent/) | 自编译 qBittorrent + Enhanced Edition | `8989` / `6881` | `nobody114/qbittorrent` |
| [env-editor](env-editor/) | `app.env` 配置文件的 Web 编辑器（带中文说明） | `8000` | `nobody114/env-editor` |
| [open-copy](open-copy/) | 局域网共享剪贴板（Flask + Socket.IO + SQLite） | `8000` | `nobody114/open-copy` |

## 快速开始

### DockerPilot（Docker 可视化管理平台）

需要挂载 `docker.sock` 才能管理容器，配置与数据库落在 `/config`。

```bash
docker run -d \
  --name dockerpilot \
  --restart unless-stopped \
  -p 20250:20250 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v ./dockerpilot/config:/config \
  nobody114/dockerpilot:latest
```

打开 `http://<host>:20250`。端口由 `APP_PORT` 控制（默认 20250），改端口时映射两侧保持一致：

```bash
-e APP_PORT=8080 -p 8080:8080
```

主要能力：Pull 镜像 / 从 URL 下载 tar 导入镜像 / 多镜像源与认证；把 `docker run` 与 `docker compose` 存成「项目」，支持 `${VAR_NAME}` 路径变量与多套变量方案；批量组合多个镜像与项目一键无人值守执行；容器启停删、看日志。详见 [DockerPilot/README.md](DockerPilot/README.md)。

### DockerTarUpdater

```bash
docker run -d \
  --name dockertarupdater \
  --restart unless-stopped \
  -p 3006:3006 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v ./dockertarupdater:/config \
  nobody114/dockertarupdater:latest
```

打开 `http://<host>:3006`。支持 Cron 与「间隔分钟」两种调度，重建容器时保留原端口/卷/环境变量。

### nginx-fancyindex

```bash
docker run -d \
  --restart=always \
  --name nginx-file \
  -p 6008:80 \
  -v /path/to/your/www:/www \
  nobody114/nginx-fancyindex:latest
```

站点根目录固定为容器内 `/www`，主题与 `file.conf` 已打进镜像。

### qBittorrent

```bash
docker run -d \
  --name qbittorrent \
  --restart unless-stopped \
  -e QB_WEBUI_PORT=8989 \
  -e UID=1000 \
  -e GID=1000 \
  -e UMASK=022 \
  -p 6881:6881 \
  -p 6881:6881/udp \
  -p 8989:8989 \
  -v ./qbittorrent/config:/config \
  -v ./Downloads:/Downloads \
  nobody114/qbittorrent:latest
```

版本由 `qBittorrent/Dockerfile` 里的 `QBITTORRENT_VER` / `QBITTORRENT_EE_VER` 决定，构建时打进 tag。

### env-editor

```bash
docker run -d \
  --name env-editor \
  --restart unless-stopped \
  -p 8000:8000 \
  -v /path/to/config:/config \
  nobody114/env-editor:latest
```

读取并编辑 `/config/app.env`，`descriptions.json` 提供 23 项配置的中文说明。

### open-copy

```bash
docker run -d \
  --name open-copy \
  --restart unless-stopped \
  -p 8000:8000 \
  -v ./open-copy/clipboard.db:/clipboard.db \
  nobody114/open-copy:latest
```

打开 `http://<host>:8000`，多设备共享文本，停止输入 3 秒自动保存。数据库 `clipboard.db` 默认写在容器根目录，挂载出来才能持久化。

## 自动构建

| 工作流 | 触发条件 | 产出 |
|---|---|---|
| `docker-publish.yml`（DockerPilot） | 仅手动 `workflow_dispatch` | `nobody114/dockerpilot:latest` |
| `DockerTarUpdater.yml` | 推送 `DockerTarUpdater/**` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `nginx-fancyindex.yml` | 推送 `nginx-fancyindex/**` | `:latest`、`:BUILD_DATE` |
| `qBittorrent.yml` | 推送 `qBittorrent/Dockerfile`、`qBittorrent/root/**` | `:latest`、`:版本号` |
| `env-editor.yml` | 推送 `env-editor/**` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `open-copy.yml` | 推送 `open-copy/**` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |

- DockerPilot 是前后端分离项目，工作流会先在 CI 里 `cd DockerPilot/web && npm install && npm run build` 生成 `web/dist` 再构建镜像（`Dockerfile` 依赖 `COPY web/dist/`）。
- 需要的仓库 Secrets：`DOCKER_USERNAME`、`DOCKER_PASSWORD`。
- 除 DockerPilot 外的五个工作流都带 `workflow_dispatch`，也可在 Actions 页面手动触发。

## 目录结构

```
.
├── .github/workflows/     # 6 个项目各一个构建流水线
├── DockerPilot/           # FastAPI + Vue3 管理平台
│   ├── app/              # 后端（api / core / db / models）
│   ├── web/              # 前端（Vue 3 + Ant Design Vue + Vite）
│   ├── config.yaml
│   └── docker-compose.yml
├── DockerTarUpdater/      # Flask + SocketIO，镜像 tar 自动升级
├── nginx-fancyindex/      # nginx + flat 主题 + file.conf
├── qBittorrent/           # 自编译 EE 版，含 libtorrent 构建
├── env-editor/            # Flask，app.env 编辑器
└── open-copy/             # Flask + Socket.IO 共享剪贴板
```

## 致谢

`qBittorrent` 参考 [gshang2017/docker](https://github.com/gshang2017/docker)，`nginx-fancyindex` 基于 [shiharuharu/docker-nginx-fancyindex](https://github.com/shiharuharu/docker-nginx-fancyindex) 与 [alehaa/nginx-fancyindex-flat-theme](https://github.com/alehaa/nginx-fancyindex-flat-theme)。
