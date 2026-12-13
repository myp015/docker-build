# docker-build

**只放构建流水线的仓库**。每条工作流在 Actions 页面手动触发，从私有源码库 [myp015/docker-src](https://github.com/myp015/docker-src) 取构建上下文，产出 `linux/amd64` + `linux/arm64` 双架构镜像推到 Docker Hub。

镜像名前缀分两组：`nobody114/`（DockerPilot、DockerTarUpdater、qBittorrent、env-editor、open-copy）与 `myp015/`（nginx-fancyindex、Emby、nav、NAS-Tools、frps、frpc、wxchat）。

> 为什么拆开：本仓库是公开的，Actions 分钟数不占私有额度，双架构构建很吃时间；源码放私有库只管存放，不跑任何流水线。

## 项目一览

| 项目 | 用途 | 容器端口 | 镜像 | 源码 |
|---|---|---|---|---|
| DockerPilot | Docker 可视化管理平台（镜像拉取/导入、项目编排、批量执行、容器管理） | `20250` | `nobody114/dockerpilot` | [src](https://github.com/myp015/docker-src/tree/main/DockerPilot) |
| DockerTarUpdater | 从自定义 URL 下载 tar 镜像，自动重建并升级运行中的容器 | `3006` | `nobody114/dockertarupdater` | [src](https://github.com/myp015/docker-src/tree/main/DockerTarUpdater) |
| nginx-fancyindex | 只读目录文件站：nginx + fancyindex 中文主题，支持防盗链白名单 | `80` | `myp015/nginx-fancyindex` | [src](https://github.com/myp015/docker-src/tree/main/nginx-fancyindex) |
| qBittorrent | 自编译 qBittorrent + Enhanced Edition | `8989` / `6881` | `nobody114/qbittorrent` | [src](https://github.com/myp015/docker-src/tree/main/qBittorrent) |
| env-editor | `app.env` 配置文件的 Web 编辑器（带中文说明） | `8000` | `nobody114/env-editor` | [src](https://github.com/myp015/docker-src/tree/main/env-editor) |
| frps | frp 内网穿透服务端（官方二进制，构建时实时取最新版） | `7000` / `7500` / `80` / `443` | `myp015/frps` | [src](https://github.com/myp015/docker-src/tree/main/frps) |
| frpc | frp 内网穿透客户端（官方二进制，构建时实时取最新版） | 无（出站） | `myp015/frpc` | [src](https://github.com/myp015/docker-src/tree/main/frpc) |
| open-copy | 局域网共享剪贴板（Flask + Socket.IO + SQLite） | `8000` | `nobody114/open-copy` | [src](https://github.com/myp015/docker-src/tree/main/open-copy) |
| emby | Emby 增强镜像（官方 base + 破解 patch + 前端增强 + 海报轮播开关） | `8096` | `myp015/embyserver` | [src](https://github.com/myp015/docker-src/tree/main/emby) |
| nav | Sun-Panel 定制版导航页（含 hello_favicon 图标服务） | `3002` | `myp015/nav` | [src](https://github.com/myp015/docker-src/tree/main/nav) |
| nas-tools | NAS-Tools 运行镜像（依赖预装，启动时从 gitee 拉代码） | `3000` | `myp015/nas-tools` | [src](https://github.com/myp015/docker-src/tree/main/nas-tools) |
| wxchat | 企业微信（微信代理）转发服务，纯 nginx 静态镜像 | `80` | `myp015/wxchat` | [src](https://github.com/myp015/docker-src/tree/main/wxchat) |

## 怎么发一个版本

1. 改源码：推到 `myp015/docker-src`（本仓库不含源码，推送不会触发任何构建）
2. 构建：本仓库 **Actions** → 左侧选对应工作流 → **Run workflow** → 选分支 `master` → 运行
3. 产物：双架构镜像推到 Docker Hub，tag 见下表

## 工作流

| 工作流 | 构建上下文 | 产出 tag |
|---|---|---|
| `docker-publish.yml`（DockerPilot） | `./src/DockerPilot` | `nobody114/dockerpilot:latest` |
| `DockerTarUpdater.yml` | `./src/DockerTarUpdater` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `nginx-fancyindex.yml` | `./src/nginx-fancyindex` | `myp015/nginx-fancyindex:latest`、`:BUILD_DATE`、`:nginx-1.30.9-fancyindex-0.6.0` |
| `qBittorrent.yml` | `./src/qBittorrent` | `:latest`、`:版本号` |
| `env-editor.yml` | `./src/env-editor` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `open-copy.yml` | `./src/open-copy` | `:latest`、`:BUILD_DATE`、`:python-X.Y` |
| `emby.yml` | `./src/emby` | `myp015/embyserver:latest`、`:官方版本号` |
| `nav.yml` | `./src/nav` | `myp015/nav:latest`、`:前端版本号` |
| `nas-tools.yml` | `./src/nas-tools/docker` | `myp015/nas-tools:latest`、`:APP_VERSION` |
| `frp.yml` | `./src/frps`、`./src/frpc`（matrix） | `myp015/frps:latest`、`:v版本号`；`myp015/frpc` 同上 |
| `wxchat.yml` | `./src/wxchat` | `myp015/wxchat:latest`、`:BUILD_DATE` |

### 各条流水线的特殊处理

- **DockerPilot** 前后端分离，CI 先 `cd src/DockerPilot/web && npm install && npm run build` 生成 `web/dist` 再构建（`Dockerfile` 依赖 `COPY web/dist/`）。
- **emby** 用 `dotnet publish` 把 `src/emby/tools/emby-patch2` 重编译到 `patcher-bin/`，再基于官方 `emby/embyserver` 构建；patcher 在 `$BUILDPLATFORM` 原生执行，跨架构不走 QEMU。可输入 `emby_version` 指定官方版本（默认 `latest` 自动探测）。
- **nav** 前端与两个 go 阶段固定 `--platform=$BUILDPLATFORM`，用 `GOOS/GOARCH=$TARGETARCH` 交叉编译，arm64 不经 QEMU（否则 node/V8 会 SIGILL）。
- **nas-tools** 构建前把 `package_list.txt`、`requirements.txt` 复制进 `src/nas-tools/docker/`，再以该目录为上下文。
- **nginx-fancyindex** 先构建 amd64 的 `:smoke` 镜像跑 `tests/smoke.sh`（版本、目录列表、主题资源、防盗链开关），通过后才推双架构。
- **frp** 不锁版本：触发时用 `curl` 跟随 `fatedier/frp` 的 `releases/latest` 解析版本号，作为 `FRP_VERSION` 传给 Dockerfile（`frps`、`frpc` 两个 job 并行）。需要复现旧镜像时在 `frp_version` 输入框填 `x.y.z`。两个目录只留 `Dockerfile` + 默认 `toml`，二进制按 `TARGETARCH` 从官方 release 下载。

## 必需的 Secrets

| Secret | 用途 |
|---|---|
| `SRC_TOKEN` | 读私有库 `myp015/docker-src` 的 PAT（`Contents: Read` 即可）。缺它所有工作流会在 checkout 步骤失败 |
| `DOCKER_USERNAME` / `DOCKER_PASSWORD` | 推 Docker Hub；工作流同时兼容 `DOCKERHUB_USERNAME` / `DOCKERHUB_PASSWORD` |

## 目录结构

```
.
├── .github/workflows/     # 11 条流水线（frp 一条管两个镜像）
│   ├── docker-publish.yml      # DockerPilot
│   ├── DockerTarUpdater.yml
│   ├── nginx-fancyindex.yml
│   ├── qBittorrent.yml
│   ├── env-editor.yml
│   ├── frp.yml                 # frps + frpc
│   ├── open-copy.yml
│   ├── emby.yml
│   ├── nav.yml
│   ├── nas-tools.yml
│   └── wxchat.yml
└── README.md
```

源码全部在 [myp015/docker-src](https://github.com/myp015/docker-src)（私有），目录名与本仓库工作流一一对应。

## 快速开始

以下是各镜像的运行方式，源码目录下的 README 有更细的说明。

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

主要能力：Pull 镜像 / 从 URL 下载 tar 导入镜像 / 多镜像源与认证；把 `docker run` 与 `docker compose` 存成「项目」，支持 `${VAR_NAME}` 路径变量与多套变量方案；批量组合多个镜像与项目一键无人值守执行；容器启停删、看日志。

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

打开 `http://<host>:6008`。防盗链默认关闭；设为 `FANCYINDEX_ANTI_HOTLINK=on` 时用 `FANCYINDEX_ALLOWED_REFERERS="example.com *.example.com"` 指定白名单（域名不合法会让容器启动即失败）。也可以在源码目录里 `mkdir -p www && docker compose up -d`，默认挂载 `./www`。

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

打开 `http://<host>:8096`。首页海报轮播可用 `/config/config/ext.sh` 里的 `EMBY_SWIPER=0` 关闭（或环境变量 `-e EMBY_SWIPER=0`）。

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

镜像只含运行时（Alpine + s6 + Python 依赖），**代码在容器启动时从 gitee 拉取**并自动更新，所以源码库里只有构建所需的 `docker/`、`requirements.txt`、`package_list.txt`、`version.py`。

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

### frps（内网穿透服务端）

镜像里是从 `fatedier/frp` 官方 release 取的原版二进制，`/frp` 里带一份默认 `frps.toml`。挂载 `/frp` 后以宿主配置为准。

```bash
docker run -d \
  --name frps \
  --restart unless-stopped \
  --network host \
  -v ./frps:/frp \
  myp015/frps:latest
```

先跑一次生成 `./frps/frps.toml`，改掉 `auth.token`、`webServer.password` 后再重启。`--network host` 是为了让 vhost 的 80/443、7000、7500 以及 `allowPorts` 保留端口（10001-50000）都能直通；不用 host 模式就逐个 `-p` 映射，并同步调整 toml 里的端口。Web 面板默认 `http://<host>:7500`（admin/admin）。

### frpc（内网穿透客户端）

```bash
docker run -d \
  --name frpc \
  --restart unless-stopped \
  -v ./frpc:/frp \
  myp015/frpc:latest
```

`./frpc/frpc.toml` 里填 `serverAddr` / `serverPort` / `auth.token` 与 `[[proxies]]` 条目；改完 `docker restart frpc` 生效。frpc 自身不监听端口，需要 host 网络时再加 `--network host`（反代本机服务会用到 `127.0.0.1`）。

> 两个镜像 tag 与二进制版本一致（`:latest` 跟 `:v0.70.0` 这类），`docker inspect` 里的 `org.opencontainers.image.version` 可查实际版本。

### wxchat（企业微信代理）

给 MoviePilot 之类的工具做微信推送时的固定出口，nginx 把 `/cgi-bin/*` 反代到 `qyapi.weixin.qq.com`。

```bash
docker run -d \
  --name wxchat \
  --restart=always \
  -p 80:80 \
  myp015/wxchat:latest
```

浏览器打开 `http://<host>` 显示「微信代理搭建成功」即就绪，业务侧把企微 API 地址指向 `http://<host>` 即可。

## 致谢

`qBittorrent` 参考 [gshang2017/docker](https://github.com/gshang2017/docker)，`nginx-fancyindex` 基于 [shiharuharu/docker-nginx-fancyindex](https://github.com/shiharuharu/docker-nginx-fancyindex) 与 [alehaa/nginx-fancyindex-flat-theme](https://github.com/alehaa/nginx-fancyindex-flat-theme)，Emby 破解方案参考 [amilys/embyserver](https://hub.docker.com/r/amilys/embyserver)，`nav` 基于 [Sun-Panel](https://github.com/hslr-s/sun-panel)，`frps`/`frpc` 的镜像布局参考 [stilleshan/frps](https://github.com/stilleshan/frps) 与 [stilleshan/frpc](https://github.com/stilleshan/frpc)（二进制来自 [fatedier/frp](https://github.com/fatedier/frp)），`wxchat` 来自 [DDS-Derek/wxchat-Docker](https://github.com/DDS-Derek/wxchat-Docker)。
