# docker-build

自用 Docker 镜像合集：每个子项目都是「源码 + Dockerfile + GitHub Actions」，改动推送后自动构建并发布到 Docker Hub，默认 `linux/amd64` + `linux/arm64` 双架构。镜像名前缀分两组：`nobody114/`（DockerPilot、DockerTarUpdater、qBittorrent、env-editor、open-copy）与 `myp015/`（nginx-fancyindex、Emby、nav、NAS-Tools）。

## 项目一览

| 项目 | 用途 | 容器端口 | 镜像 |
|---|---|---|---|
| [DockerPilot](DockerPilot/) | Docker 可视化管理平台（镜像拉取/导入、项目编排、批量执行、容器管理） | `20250` | `nobody114/dockerpilot` |
| [DockerTarUpdater](DockerTarUpdater/) | 从自定义 URL 下载 tar 镜像，自动重建并升级运行中的容器 | `3006` | `nobody114/dockertarupdater` |
| [nginx-fancyindex](nginx-fancyindex/) | 只读目录文件站：nginx + fancyindex 中文主题，支持防盗链白名单 | `80` | `myp015/nginx-fancyindex` |
| [qBittorrent](qBittorrent/) | 自编译 qBittorrent + Enhanced Edition | `8989` / `6881` | `nobody114/qbittorrent` |
| [env-editor](env-editor/) | `app.env` 配置文件的 Web 编辑器（带中文说明） | `8000` | `nobody114/env-editor` |
| [open-copy](open-copy/) | 局域网共享剪贴板（Flask + Socket.IO + SQLite） | `8000` | `nobody114/open-copy` |
| [emby](emby/) | Emby 增强镜像（官方 base + 破解 patch + 前端增强 + 海报轮播开关） | `8096` | `myp015/embyserver` |
| [nav](nav/) | Sun-Panel 定制版导航页（含 hello_favicon 图标服务） | `3002` | `myp015/nav` |
| [nas-tools](nas-tools/) | NAS-Tools 运行镜像（依赖预装，启动时从 gitee 拉代码） | `3000` | `myp015/nas-tools` |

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

只读目录文件站，主题与 `file.conf` 打进镜像，站点根固定为容器内 `/www`。

```bash
docker run -d \
  --restart=always \
  --name nginx-file \
  -p 6008:80 \
  -v /path/to/your/www:/www:ro \
  -e FANCYINDEX_ANTI_HOTLINK=off \
  myp015/nginx-fancyindex:latest
```

打开 `http://<host>:6008`。防盗链默认关闭；设为 `FANCYINDEX_ANTI_HOTLINK=on` 时用 `FANCYINDEX_ALLOWED_REFERERS="example.com *.example.com"` 指定白名单（域名不合法会让容器启动即失败）。也可以直接在 `nginx-fancyindex/` 目录里 `mkdir -p www && docker compose up -d`，默认挂载 `./www`。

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

### emby（Emby 增强镜像）

基于官方 `emby/embyserver`，构建期 patch DLL / JS / HTML / Web.dll，加上前端增强（破解注册注入、外部播放器、首页海报轮播）与启动触发链。

```bash
docker run -d \
  --name emby \
  --restart unless-stopped \
  -p 8096:8096 \
  -e UID=1000 \
  -e GID=1000 \
  -v ./emby/config:/config \
  -v /path/to/media:/mnt/share1 \
  myp015/embyserver:latest
```

打开 `http://<host>:8096`。首页海报轮播可用 `/config/config/ext.sh` 里的 `EMBY_SWIPER=0` 关闭（或环境变量 `-e EMBY_SWIPER=0`）。基础版本由工作流输入 `emby_version` 控制（默认 `latest` 自动探测版本号）。详见 [emby/README.md](emby/README.md)。

### nav（Sun-Panel 定制版）

前端 Vue + Go 服务 + hello_favicon 图标服务，由 supervisord 同时托管。

```bash
docker run -d \
  --name nav \
  --restart unless-stopped \
  -p 3002:3002 \
  -v ./nav/conf:/app/conf \
  -v ./nav/uploads:/app/uploads \
  -v ./nav/database:/app/database \
  myp015/nav:latest
```

打开 `http://<host>:3002`。

### nas-tools

镜像只含运行时（Alpine + s6 + Python 依赖），**代码在容器启动时从 gitee 拉取**并自动更新，所以仓库里只放构建所需的 `docker/`、`requirements.txt`、`package_list.txt`、`version.py`。

```bash
docker run -d \
  --name nas-tools \
  --restart unless-stopped \
  -p 3000:3000 \
  -e PUID=0 \
  -e PGID=0 \
  -e UMASK=000 \
  -v ./nas-tools/config:/config \
  myp015/nas-tools:latest
```

打开 `http://<host>:3000`。设置 `NASTOOL_AUTO_UPDATE=false` 可关闭启动时的自动更新。

## 自动构建

| 工作流 | 触发条件 | 产出 |
|---|---|---|
| `docker-publish.yml`（DockerPilot） | 仅手动 `workflow_dispatch` | `nobody114/dockerpilot:latest` |
| `DockerTarUpdater.yml` | 推送 `DockerTarUpdater/**` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `nginx-fancyindex.yml` | 推送 `nginx-fancyindex/**` | `myp015/nginx-fancyindex:latest`、`:BUILD_DATE`、`:nginx-1.30.7-fancyindex-0.6.0` |
| `qBittorrent.yml` | 推送 `qBittorrent/Dockerfile`、`qBittorrent/root/**` | `:latest`、`:版本号` |
| `env-editor.yml` | 推送 `env-editor/**` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `open-copy.yml` | 推送 `open-copy/**` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `emby.yml` | 推送 `emby/**`，或手动指定官方版本 | `myp015/embyserver:latest`、`:官方版本号` |
| `nav.yml` | 推送 `nav/**` | `myp015/nav:latest`、`:前端版本号` |
| `nas-tools.yml` | 推送 `nas-tools/**` | `myp015/nas-tools:latest`、`:APP_VERSION` |

- DockerPilot 是前后端分离项目，工作流会先在 CI 里 `cd DockerPilot/web && npm install && npm run build` 生成 `web/dist` 再构建镜像（`Dockerfile` 依赖 `COPY web/dist/`）。
- `emby.yml` 会用 `dotnet publish` 重新编译 `emby/tools/emby-patch2` 到 `patcher-bin/`，再基于官方 `emby/embyserver` 构建；patcher 在 `$BUILDPLATFORM` 上原生执行，跨架构不需要 QEMU。
- `nas-tools.yml` 构建前把 `package_list.txt`、`requirements.txt` 复制进 `nas-tools/docker/`，再以该目录为构建上下文（`Dockerfile` 的 `COPY` 路径按此设计）。
- `nginx-fancyindex.yml` 先构建 amd64 的 `:smoke` 镜像跑 `tests/smoke.sh`（校验 nginx/fancyindex 版本、目录列表、主题资源、防盗链开关），通过后才构建并推送双架构。
- nav / nas-tools / emby 的 arm64 构建会走 QEMU（nav 的 go 编译最明显），首次完整构建大约 10–20 分钟。
- 需要的仓库 Secrets：`DOCKER_USERNAME`、`DOCKER_PASSWORD`（新工作流同时兼容 `DOCKERHUB_USERNAME` / `DOCKERHUB_PASSWORD`）。
- 除 DockerPilot 外的八个工作流都带 `workflow_dispatch`，也可在 Actions 页面手动触发。

## 目录结构

```
.
├── .github/workflows/     # 9 个项目各一个构建流水线
├── DockerPilot/           # FastAPI + Vue3 管理平台
│   ├── app/              # 后端（api / core / db / models）
│   ├── web/              # 前端（Vue 3 + Ant Design Vue + Vite）
│   ├── config.yaml
│   └── docker-compose.yml
├── DockerTarUpdater/      # Flask + SocketIO，镜像 tar 自动升级
├── nginx-fancyindex/      # nginx + fancyindex 中文主题 + 防盗链 entrypoint + tests/smoke.sh
├── qBittorrent/           # 自编译 EE 版，含 libtorrent 构建
├── env-editor/            # Flask，app.env 编辑器
├── open-copy/             # Flask + Socket.IO 共享剪贴板
├── emby/                  # 官方 base + patcher-bin 破解 + emby/ 前端增强与触发链
├── nav/                   # Sun-Panel 定制版（Vue + Go + hello_favicon）
└── nas-tools/             # 仅构建所需：docker/ + requirements.txt + package_list.txt + version.py
```

## 致谢

`qBittorrent` 参考 [gshang2017/docker](https://github.com/gshang2017/docker)，`nginx-fancyindex` 基于 [shiharuharu/docker-nginx-fancyindex](https://github.com/shiharuharu/docker-nginx-fancyindex) 与 [alehaa/nginx-fancyindex-flat-theme](https://github.com/alehaa/nginx-fancyindex-flat-theme)，Emby 破解方案参考 [amilys/embyserver](https://hub.docker.com/r/amilys/embyserver)，`nav` 基于 [Sun-Panel](https://github.com/hslr-s/sun-panel)。
