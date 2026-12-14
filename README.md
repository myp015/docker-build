# docker-build

**只放构建流水线的仓库**。每条工作流在 Actions 页面手动触发，从私有源码库 [myp015/docker-src](https://github.com/myp015/docker-src) 取构建上下文，产出 `linux/amd64` + `linux/arm64` 双架构镜像推到 Docker Hub。

所有镜像统一在 `myp015/` 账号下：`dockerpilot`、`dockertarupdater`、`qbittorrent`、`env-editor`、`open-copy`、`nginx-fancyindex`、`embyserver`、`nav`、`nas-tools`、`frps`、`frpc`、`wxchat`、`transmission`（最后一个是上游镜像的改名镜像，不构建）。

> 为什么拆开：本仓库是公开的，Actions 分钟数不占私有额度，双架构构建很吃时间；源码放私有库只管存放，不跑任何流水线。

> 部署看 [Docker Compose 部署](#docker-compose-部署)（`compose/` 目录下一个服务一个文件，共 13 个），单个容器跑法见文末 [单容器运行](#单容器运行)。

## 项目一览

| 项目 | 用途 | 容器端口 | 镜像 | 源码 |
|---|---|---|---|---|
| DockerPilot | Docker 可视化管理平台（镜像拉取/导入、项目编排、批量执行、容器管理） | `20250` | `myp015/dockerpilot` | [src](https://github.com/myp015/docker-src/tree/main/DockerPilot) |
| DockerTarUpdater | 从自定义 URL 下载 tar 镜像，自动重建并升级运行中的容器 | `3006` | `myp015/dockertarupdater` | [src](https://github.com/myp015/docker-src/tree/main/DockerTarUpdater) |
| nginx-fancyindex | 只读目录文件站：nginx + fancyindex 中文主题，支持防盗链白名单 | `80` | `myp015/nginx-fancyindex` | [src](https://github.com/myp015/docker-src/tree/main/nginx-fancyindex) |
| qBittorrent | 自编译 qBittorrent + Enhanced Edition | `8989` / `6881` | `myp015/qbittorrent` | [src](https://github.com/myp015/docker-src/tree/main/qBittorrent) |
| env-editor | `app.env` 配置文件的 Web 编辑器（带中文说明） | `8000` | `myp015/env-editor` | [src](https://github.com/myp015/docker-src/tree/main/env-editor) |
| frps | frp 内网穿透服务端（官方二进制，实时取最新版；默认仅 `bindPort = 3699`） | `3699` | `myp015/frps` | [src](https://github.com/myp015/docker-src/tree/main/frps) |
| frpc | frp 客户端 + 零鉴权 Web 管理页（浏览器改配置/增删隧道/看日志） | `7070` | `myp015/frpc` | [src](https://github.com/myp015/docker-src/tree/main/frpc) |
| open-copy | 局域网共享剪贴板（Flask + Socket.IO + SQLite） | `8000` | `myp015/open-copy` | [src](https://github.com/myp015/docker-src/tree/main/open-copy) |
| emby | Emby 增强镜像（官方 base + 破解 patch + 前端增强 + 海报轮播开关） | `8096` | `myp015/embyserver` | [src](https://github.com/myp015/docker-src/tree/main/emby) |
| nav | Sun-Panel 定制版导航页（含 hello_favicon 图标服务） | `3002` | `myp015/nav` | [src](https://github.com/myp015/docker-src/tree/main/nav) |
| nas-tools | NAS-Tools 运行镜像（依赖预装，启动时从 gitee 拉代码） | `3000` | `myp015/nas-tools` | [src](https://github.com/myp015/docker-src/tree/main/nas-tools) |
| wxchat | 企业微信（微信代理）转发服务，纯 nginx 静态镜像 | `5999`→`80` | `myp015/wxchat` | [src](https://github.com/myp015/docker-src/tree/main/wxchat) |
| transmission | `linuxserver/transmission` 的**改名镜像**（原样复制，digest 不变，见下文） | `9091` / `51413` | `myp015/transmission` | [上游](https://github.com/linuxserver/docker-transmission) |

## 怎么发一个版本

1. 改源码：推到 `myp015/docker-src`（本仓库不含源码，推送不会触发任何构建）
2. 构建：本仓库 **Actions** → 左侧选对应工作流 → **Run workflow** → 选分支 `master` → 运行
3. 产物：双架构镜像推到 Docker Hub，tag 见下表

## 工作流

| 工作流 | 构建上下文 | 产出 tag |
|---|---|---|
| `docker-publish.yml`（DockerPilot） | `./src/DockerPilot` | `myp015/dockerpilot:latest` |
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
| `transmission.yml` | 上游 `lscr.io/linuxserver/transmission`（**不构建，只改名**） | `myp015/transmission:<上游 tag>` |

### 各条流水线的特殊处理

- **DockerPilot** 前后端分离，CI 先 `cd src/DockerPilot/web && npm install && npm run build` 生成 `web/dist` 再构建（`Dockerfile` 依赖 `COPY web/dist/`）。
- **emby** 用 `dotnet publish` 把 `src/emby/tools/emby-patch2` 重编译到 `patcher-bin/`，再基于官方 `emby/embyserver` 构建；patcher 在 `$BUILDPLATFORM` 原生执行，跨架构不走 QEMU。可输入 `emby_version` 指定官方版本（默认 `latest` 自动探测）。
- **nav** 前端与两个 go 阶段固定 `--platform=$BUILDPLATFORM`，用 `GOOS/GOARCH=$TARGETARCH` 交叉编译，arm64 不经 QEMU（否则 node/V8 会 SIGILL）。
- **nas-tools** 构建前把 `package_list.txt`、`requirements.txt` 复制进 `src/nas-tools/docker/`，再以该目录为上下文。
- **nginx-fancyindex** 先构建 amd64 的 `:smoke` 镜像跑 `tests/smoke.sh`（版本、目录列表、主题资源、防盗链开关），通过后才推双架构。
- **frp** 不锁版本：触发时用 `curl` 跟随 `fatedier/frp` 的 `releases/latest` 解析版本号，作为 `FRP_VERSION` 传给 Dockerfile（`frps`、`frpc` 两个 job 并行）。需要复现旧镜像时在 `frp_version` 输入框填 `x.y.z`。两个目录只留运行必需文件，二进制按 `TARGETARCH` 从官方 release 下载。
- **frpc** 带零鉴权 Web 管理页，流水线先构建 amd64 的 `:smoke` 镜像跑 `src/frpc/tests/smoke.sh`（页面可达、默认配置由 entrypoint 生成、保存后配置落盘、非法输入返回 400），通过后才推双架构。
- **frps** 同样先跑 `src/frps/tests/smoke.sh`：把**空目录**挂到 `/frp` 后容器能否起来（回归二进制被挂载遮住的坑）、默认配置是否落地、3699 是否监听、已有配置是否被覆盖。
- **transmission** 没有自研源码，流水线**不构建任何东西**：用 `skopeo copy --all --preserve-digests` 把上游 `lscr.io/linuxserver/transmission` 的多架构 manifest 原样复制到 `myp015/transmission`（层与 digest 都不变，也就不用担心 arm64 丢架构——`docker pull/tag/push` 只能拿到 runner 本机架构）。复制完脚本逐平台比对 digest，不一致直接失败，结果写进 Actions Summary。输入框里 `source_tag` 换上游版本，`dest_tag` 留空则沿用同名 tag。

## 必需的 Secrets

| Secret | 用途 |
|---|---|
| `SRC_TOKEN` | 读私有库 `myp015/docker-src` 的 PAT（`Contents: Read` 即可）。缺它所有工作流会在 checkout 步骤失败 |
| `DOCKER_USERNAME` / `DOCKER_PASSWORD` | 推 Docker Hub；工作流同时兼容 `DOCKERHUB_USERNAME` / `DOCKERHUB_PASSWORD` |

`transmission.yml` 只需要 Docker Hub 这两个（不 checkout 私有库，因此不需要 `SRC_TOKEN`）。

## 目录结构

```
.
├── .github/workflows/     # 12 条流水线（frp 一条管两个镜像）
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
│   ├── transmission.yml        # 上游镜像改名，不构建
│   └── wxchat.yml
├── compose/               # 部署编排：一个服务一个文件，共 13 个（不参与构建）
│   ├── README.md               # 文件/端口/容器名对照表
│   ├── dockerpilot.yaml
│   ├── dockertarupdater.yaml
│   ├── env-editor.yaml
│   ├── open-copy.yaml
│   ├── qbittorrent.yaml
│   ├── emby.yaml
│   ├── nginx-fancyindex.yaml
│   ├── nas-tools.yaml
│   ├── nav.yaml
│   ├── frps.yaml
│   ├── frpc.yaml
│   ├── transmission.yaml
│   └── wxchat.yaml
└── README.md
```

源码全部在 [myp015/docker-src](https://github.com/myp015/docker-src)（私有），目录名与本仓库工作流一一对应。

首次部署会在 `compose/` 下生成运行时目录（已 gitignore，不属于仓库内容）：每个服务一个同名目录（`compose/<服务>`）放配置，`compose/video/` 放媒体与下载。

## Docker Compose 部署

部署文件在 `compose/` 目录下，**一个服务一个文件，共 13 个**。每份都自包含：镜像、端口、挂载、环境变量全部写死，**没有任何 `${VAR}` 变量，也不需要 `.env`**——想改端口或路径，直接编辑对应文件里的字符串。配置结构与 [ainas.sh](https://github.com/myp015) 生成的一致：配置目录按服务名放在 yaml 旁边（`./<服务>`）、媒体放 `./video`、默认 `network_mode: host`。

| 文件 | 服务 | 端口 | 容器名 |
|---|---|---|---|
| `compose/dockerpilot.yaml` | Docker 可视化管理平台 | `20250` | `dockerpilot-20250` |
| `compose/dockertarupdater.yaml` | tar 镜像升级器 | `3006` | `dockertarupdater-3006` |
| `compose/env-editor.yaml` | app.env 编辑器 | `8000` | `env-editor-8000` |
| `compose/open-copy.yaml` | 局域网共享剪贴板 | `8001`→`8000` | `open-copy-8001` |
| `compose/qbittorrent.yaml` | qBittorrent EE | `8989` / `6881` | `qbittorrent-8989` |
| `compose/transmission.yaml` | transmission | `9091` / `51413` | `transmission-9091` |
| `compose/emby.yaml` | Emby 增强版 | `8096` | `emby-8096` |
| `compose/nginx-fancyindex.yaml` | 只读文件站 | `6008`→`80` | `nginx-fancyindex-6008` |
| `compose/nas-tools.yaml` | NAS-Tools | `3000` | `nas-tools-3000` |
| `compose/nav.yaml` | Sun-Panel 导航页 | `3002` | `nav-3002` |
| `compose/frps.yaml` | frp 内网穿透服务端 | `3699` | `frps-3699` |
| `compose/frpc.yaml` | frp 客户端 + Web 管理页 | `7070` | `frpc-7070` |
| `compose/wxchat.yaml` | 企业微信代理 | `5999`→`80` | `wxchat-5999` |

**网络模式**：10 个服务用 `network_mode: host`（端口即宿主端口，没有 `ports` 映射，改端口＝改容器内监听端口变量）；`open-copy`（`8001`→内部 8000）、`nginx-fancyindex`（`6008`→内部 80）、`wxchat`（`5999`→内部 80）三个走 bridge + 端口映射。

每份文件的 `name:` 是独立项目名（`myp015-<服务>`），单文件 `up` / `down` / `pull` 只作用于自己，不会把别的服务当 orphan 清掉。

### 1. 前置条件

需要 Docker Engine 20.10+ 和 Compose v2（命令是 `docker compose`，中间有空格，不是老版的 `docker-compose`）：

```bash
docker version --format '{{.Server.Version}}'
docker compose version
```

| 平台 | 安装方式 |
|---|---|
| Debian / Ubuntu | `curl -fsSL https://get.docker.com \| sh`，然后 `sudo usermod -aG docker $USER` 重新登录 |
| 群晖 DSM 7.2+ | 套件中心装 **Container Manager**，自带 compose；也可以 SSH 上去直接用命令行 |
| 威联通 / 极空间 / 绿联 | 自带 Docker 应用，确认 `docker compose version` 能跑 |
| Windows / macOS | 装 Docker Desktop，默认包含 compose |

群晖上如果 `docker compose` 报 command not found，试 `docker-compose`（老版本 v1），或者先在 Container Manager 的「项目」里创建，把 `compose/` 下对应单个 yaml 的内容粘进去。

### 2. 拿到文件

```bash
git clone https://github.com/myp015/docker-build.git
cd docker-build
ls compose/
```

不用 git 的话，把 `compose/` 整个目录下载下来即可（每个 yaml 都能单独丢进群晖「项目」或 Portainer 的 Stack 里粘贴，一个文件一个栈）。

> 私有源码库 `docker-src` 里 `DockerPilot/`、`nav/`、`nginx-fancyindex/` 也各有一个 `docker-compose.yml`，那是**本地从源码构建**用的（`build: .`），日常部署用本仓库 `compose/` 里的即可。

### 3. 建好目录

配置目录就躺在 yaml 旁边：每个服务一个同名文件夹（`compose/nas-tools`、`compose/qbittorrent`…），媒体与下载统一放 `compose/video`。文件里写的是 `./<服务>`、`./video`，相对 `compose/` 解析。Docker 会自动建子目录，但**单文件挂载必须先建文件**，否则会被建成目录导致容器起不来：

```bash
cd compose
mkdir -p dockerpilot dockertarupdater emby env-editor/config frpc frps \
         nas-tools nav/{conf,uploads,database} open-copy qbittorrent \
         transmission/config video
touch open-copy/clipboard.db
```

`compose/` 下这些服务目录就是唯一需要备份的东西（配置/数据库），`compose/video` 是媒体和下载，`down` 掉容器两者都不会动。

### 4. 改端口 / 路径

没有 `.env` 了，直接编辑对应 yaml，改完必须 `docker compose -f xxx.yaml up -d`（`restart` 不会重读文件）：

```bash
vim compose/wxchat.yaml
```

| 想改什么 | 改哪里 |
|---|---|
| 端口（host 网络） | 改容器内监听端口变量：`qbittorrent.yaml` 的 `QB_WEBUI_PORT`、`dockerpilot.yaml` 的 `APP_PORT`、`frpc.yaml` 的 `WEB_PORT`、`nas-tools.yaml` 的 `WEB_PORT`；其余服务端口写死在镜像里，改要自己打包 |
| 端口（bridge 两个） | `open-copy.yaml` 的 `"8001:8000"`、`nginx-fancyindex.yaml` 的 `"6008:80"`，改左边即可 |
| 配置落盘位置 | 该文件 `volumes:` 左边，如 `./emby` → `/volume1/docker/emby` |
| 媒体根目录 | 所有 `./video:/video` 那几行（emby / qbittorrent / transmission / nas-tools），一起改才一致 |
| 文件站根目录 | `compose/nginx-fancyindex.yaml` 的 `./video:/www:ro`，默认就是把媒体目录只读暴露出来 |
| 下载目录 | 容器内统一是 `/video`；transmission 还要进 WebUI 把下载路径改成 `/video` |
| transmission 账号 | `compose/transmission.yaml` 的 `USER` / `PASS`，只在首次生成配置时写入 |
| qBittorrent 账号 | 默认 `admin` / `Abcd.1234`，在 WebUI「设置 → WebUI」里改，或删掉 `compose/qbittorrent/qBittorrent/config/qBittorrent.conf` 重来 |
| 运行用户 | 默认全部 root（`PUID/PGID=0`、`UID/GID=0`，与 ainas.sh 一致）；要改成普通用户就同时改几个 yaml 里的 `UID/GID` 和 `PUID/PGID` |
| 时区 | 每个文件的 `TZ: Asia/Shanghai` |
| Emby 海报轮播 | `compose/emby.yaml` 的 `EMBY_SWIPER: 1` → `0` |
| NAS-Tools 自动更新 | `compose/nas-tools.yaml` 的 `NASTOOL_AUTO_UPDATE: true` → `false` |
| 防盗链 | `compose/nginx-fancyindex.yaml` 的 `FANCYINDEX_ANTI_HOTLINK: "on"` + `FANCYINDEX_ALLOWED_REFERERS` 白名单 |
| env-editor 要编辑的目录 | `compose/env-editor.yaml` 的 `./env-editor/config:/config` 左边 |

**`compose/wxchat.yaml` 走 bridge，宿主 `5999` → 容器 `80`**，避开群晖 Web Station / DSM 占用的 80。想换宿主端口就改左边：

```yaml
    ports:
      - "5999:80"      # 左边可改，右边是容器内端口，别动
```

宿主 80 确实空着、又不想让业务侧带端口号，才改成 `"80:80"`。

> 所有 `./` 都相对 `compose/` 目录解析（compose 以编排文件所在目录为项目目录），所以在仓库根还是 `compose/` 里执行结果一致。NAS 上想更直观可以直接写绝对路径（如 `/volume1/docker/emby`）。

### 5. 启动

```bash
cd compose

# 起单个
docker compose -f frps.yaml up -d

# 看状态 / 跟日志 / 删掉
docker compose -f frps.yaml ps
docker compose -f frps.yaml logs -f
docker compose -f frps.yaml down

# 全量 13 个（每份文件各自一个项目，互不干扰）
for f in *.yaml; do docker compose -f "$f" up -d; done
```

不在 `compose/` 目录里执行也行，把路径写成 `-f compose/frps.yaml`；`./<服务>`、`./video` 始终相对 compose 文件解析，指向的都是 `compose/` 下的目录。

`container_name` 已固定为 `<服务>-<端口>`（`nas-tools-3000`、`emby-8096`、`frpc-7070`…），所以 `docker logs -f emby-8096`、`docker restart nav-3002` 可以直接用，不用加项目前缀。

### 6. 起其中几个

一份文件就是一个服务，起哪个就 `up` 哪个，不需要的服务连文件都不用碰，也不存在 orphan 清理的问题。

想把几个服务合成一个项目（共享默认网络、统一 `down`），显式给同一个 `-p`：

```bash
cd compose
docker compose -p myp015 -f nav.yaml -f emby.yaml -f nas-tools.yaml up -d
```

| 场景 | 命令（在 `compose/` 下执行） |
|---|---|
| NAS 三件套 | `docker compose -p myp015 -f nav.yaml -f emby.yaml -f nas-tools.yaml up -d` |
| 下载 + 文件浏览 | `docker compose -p myp015 -f qbittorrent.yaml -f nginx-fancyindex.yaml up -d` |
| 内网穿透 | `docker compose -p myp015 -f frps.yaml -f frpc.yaml up -d` |
| 运维工具 | `docker compose -p myp015 -f dockerpilot.yaml -f dockertarupdater.yaml -f env-editor.yaml -f open-copy.yaml up -d` |

> 两种方式别混着用：`-p myp015` 建出来的容器已占用同名 `container_name`，直接再用单文件 `up` 会报名字冲突。要切换就先 `docker compose -p myp015 down`，再按单文件起。

### 7. 更新镜像

```bash
cd compose
docker compose -f emby.yaml pull     # 拉某个新镜像
docker compose -f emby.yaml up -d    # 只重建有变化的容器
docker image prune -f                # 清理悬空旧镜像

# 全量更新
for f in *.yaml; do docker compose -f "$f" pull && docker compose -f "$f" up -d; done
```

- **nas-tools** 不用 `pull`，它的代码在容器启动时从 gitee 拉，`docker compose -f nas-tools.yaml restart` 就是更新。
- **emby** 更新后配置保留在 `compose/emby`，但破解 patch 是构建期打进去的，换镜像即换版本。
- 想固定版本就改对应 yaml 里的 image tag，例如 `myp015/embyserver:4.10.3.0`，别一直用 `latest`。

### 8. 停 / 删 / 迁移

| 目的 | 命令（在 `compose/` 下） |
|---|---|
| 停掉但保留容器 | `docker compose -f emby.yaml stop` |
| 停掉并删除容器（**数据不动**） | `docker compose -f emby.yaml down` |
| 全部停掉 | `for f in *.yaml; do docker compose -f "$f" down; done` |
| 删除容器 + 数据 | `down` 后 `rm -rf emby/`（在 `compose/` 下，谨慎） |
| 改过的 yaml 生效 | `docker compose -f emby.yaml up -d`（`restart` 不会重读文件） |
| 看展开后的最终配置 | `docker compose -f emby.yaml config` |

迁移到另一台机器只需拷 `compose/` 整个目录（yaml 与各服务配置目录都在里面）：

```bash
tar czf myp015-backup.tar.gz compose
```

`compose/video/`（媒体与下载）一般单独走硬盘拷贝。

### 9. 常见问题

**`Bind for 0.0.0.0:8989 failed: port is already allocated`**
端口被宿主机其他程序占了。host 网络的 10 个服务改的是容器内监听变量（`QB_WEBUI_PORT`、`APP_PORT`、`WEB_PORT`），bridge 的三个（open-copy、nginx-fancyindex、wxchat）改 `ports:` 左边。`netstat -tlnp | grep <端口>` 先找出占用者。

**`network_mode: host` 下改 `ports` 没反应**
host 网络忽略 `ports`，要么删掉它只改端口变量，要么改回 bridge 用映射。

**open-copy 起来了但连不上 / `clipboard.db` 变成了目录**
单文件挂载前文件必须存在。删掉那个目录，`touch compose/open-copy/clipboard.db` 后重新 `up -d`。

**DockerPilot / DockerTarUpdater 报 `permission denied` 读 docker.sock**
非 root 用户跑 Docker 时容器内也要有组权限，在服务里加（数字用 `stat -c '%g' /var/run/docker.sock` 的值）：

```yaml
    group_add:
      - "999"
```

**下载的文件属主是 0 / root**
默认就是 root 跑（`PUID/PGID=0`、`UID/GID=0`，与 ainas.sh 一致）。想改成普通用户，把 qbittorrent / transmission / emby / nas-tools 里的 `UID`/`GID`、`PUID`/`PGID` 一起改成 `id` 查到的值，再 `up -d --force-recreate` 并 `chown -R` 修一次存量文件。

**nas-tools 起不来 / 卡在启动更新**
`NASTOOL_AUTO_UPDATE: false` 可跳过；`REPO_URL` 必须是可访问的 gitee 仓库（当前指向 `https://gitee.com/myp015/nas-tools.git`）。

**frps 报 `exec: "/frp/frps": no such file or directory`**
旧镜像把二进制放在 `/frp` 里，被 `-v ./compose/frps:/frp` 遮住了。`docker pull myp015/frps:latest` 再 `up -d` 即可（新镜像二进制在 `/usr/local/bin/frps`，模板在 `/etc/frps/frps.toml`）。应急可只挂配置文件：`-v ./compose/frps/frps.toml:/frp/frps.toml`。

**frpc 反代宿主服务连不上**
现在是 host 网络，`localIP: 127.0.0.1` 直接指向宿主；如果改回 bridge，就会指向容器自身。

**群晖上 `docker compose` 找不到命令**
DSM 的 Container Manager 只提供 `docker-compose`（v1），或者用「项目」功能逐个导入 `compose/*.yaml`（一个文件一个项目）。

**想改成别的项目名/容器前缀**
`container_name` 是写死的（`<服务>-<端口>`）。改各文件顶部的 `name: myp015-xxx` 只影响网络与默认前缀，不影响容器名。

## 单容器运行（可选）

不想用 compose 的话，记住三条规则就能自己拼 `docker run`：

1. **除 `open-copy`、`nginx-fancyindex`、`wxchat` 外全部加 `--network host`** —— 容器端口就是宿主端口，不再写 `-p`。
2. 配置挂 `./compose/<服务>`，媒体挂 `./compose/video:/video`（路径相对执行命令的目录，也就是仓库根）。
3. 默认全部用 root 跑（`PUID/PGID=0`、`UID/GID=0`），与 `compose/` 里的写法一致。

host 型（大多数服务是这个形态）：

```bash
docker run -d --name emby-8096 --restart always --network host \
  --privileged \
  -e UID=0 -e GID=0 -e GIDLIST=0 -e TZ=Asia/Shanghai -e EMBY_SWIPER=1 \
  -v ./compose/emby:/config \
  -v ./compose/video:/video \
  myp015/embyserver:latest
```

bridge 型（只有端口撞车的那两个）：

```bash
mkdir -p compose/open-copy && touch compose/open-copy/clipboard.db
docker run -d --name open-copy-8001 --restart always -p 8001:8000 \
  -v ./compose/open-copy/clipboard.db:/clipboard.db \
  myp015/open-copy:latest

docker run -d --name wxchat-5999 --restart always -p 5999:80 \
  myp015/wxchat:latest
```

需要 docker.sock 的（dockerpilot / dockertarupdater）：

```bash
docker run -d --name dockerpilot-20250 --restart always --network host \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v ./compose/dockerpilot:/config \
  -e APP_PORT=20250 \
  myp015/dockerpilot:latest
```

其余服务照下面各节的参数拼即可，字段与 `compose/` 里对应的 yaml 一一对应。

## 各服务说明

### nas-tools（NAS-Tools）

- 访问 `http://<host>:3000`，首次进向导建账号。
- 镜像只含运行时（Alpine + s6 + Python 依赖），**代码在容器启动时从 `REPO_URL` 拉**，所以升级代码用 `restart` 即可；`NASTOOL_AUTO_UPDATE: false` 可关掉自动更新。
- `/BT_backup` 直接挂 `compose/qbittorrent/qBittorrent/data/BT_backup`，qbittorrent 的 `config` 必须整目录挂在 `compose/qbittorrent`，否则路径对不上。
- 与上游发行版的一处差异：**依赖补全**。`app/message/client/slack.py` 顶层 import `slack_sdk` / `slack_bolt`，上游 `requirements.txt` 漏列，全新镜像会 `ModuleNotFoundError` 直接崩，镜像里已补装（构建期 import 校验兜底）。`010-update` 与上游一致，未做改动。

### qbittorrent（qBittorrent EE）

- 访问 `http://<host>:8989`，默认 **`admin` / `Abcd.1234`**。密码只在 `/config` 首次初始化时写入，跑过旧版本的要删掉 `compose/qbittorrent/qBittorrent/config/qBittorrent.conf` 再重启，或直接在「设置 → WebUI」改。
- 版本由 `qBittorrent/Dockerfile` 的 `QBITTORRENT_VER` / `QBITTORRENT_EE_VER` 决定，构建时打进 tag；`QB_EE_BIN: "false"` 走标准版。
- `QB_TRACKERS_LIST_URL` + `QB_TRACKERS_UPDATE_AUTO` 启动时拉取 tracker 列表。
- 镜像关掉了 `CSRFProtection`、`HostHeaderValidation`、`LocalHostAuth`，**暴露公网前一定先改密码**。

### transmission（BitTorrent 下载器）

- 访问 `http://<host>:9091`，默认 `admin` / `Abcd.1234`（`USER`/`PASS` 仅首启写入 `settings.json` 时生效）。
- 镜像是 `lscr.io/linuxserver/transmission` 的**改名镜像**，参数、目录结构与上游文档完全一致；升级走 `transmission.yml` 工作流。
- `TRANSMISSION_WEB_HOME=/config/web` 指向自定义 WebUI，把 `transmission-web-control` 解到 `compose/transmission/config/web`；目录不存在会自动回落内置界面。
- 下载路径进 WebUI 后改成 `/video`，与 qbittorrent、emby 保持一致。

### emby（Emby 增强镜像）

- 访问 `http://<host>:8096`，首次进向导。
- 基于官方 `emby/embyserver`，构建期 patch DLL / JS / HTML / Web.dll，加上破解注册注入、外部播放器、首页海报轮播。
- `privileged: true` + `UID/GID/GIDLIST=0` 与 ainas 脚本一致；需要核显硬解就打开 yaml 里注释的 `/dev/dri`。
- `EMBY_SWIPER=0` 关掉首页海报轮播。

### nav（Sun-Panel 定制版）

- 访问 `http://<host>:3002`，首次进向导。
- 前端 Vue + Go 服务 + hello_favicon 图标服务，由 supervisord 托管；配置、上传、数据库三个目录都在 `compose/nav` 下，备份一个目录即可。

### dockerpilot（Docker 可视化管理平台）

- 访问 `http://<host>:20250`，端口由 `APP_PORT` 决定（host 网络下不再需要映射）。
- 必须挂 `/var/run/docker.sock`，否则管理不了宿主容器。
- 能力：Pull 镜像 / 从 URL 下载 tar 导入 / 多镜像源与认证；把 `docker run`、`docker compose` 存成「项目」，支持 `${VAR_NAME}` 路径变量与多套变量方案；批量无人值守执行；容器启停删、看日志。

### dockertarupdater（tar 镜像升级器）

- 访问 `http://<host>:3006`。
- 支持 Cron 与「间隔分钟」两种调度，重建容器时保留原端口/卷/环境变量；需要 docker.sock。

### env-editor（app.env 编辑器）

- 访问 `http://<host>:8000`，读取并编辑 `/config/app.env`，`descriptions.json` 提供 23 项配置的中文说明。
- `/config` 挂的是「要编辑的 app.env 所在目录」，不是程序目录。

### open-copy（局域网共享剪贴板）

- 访问 `http://<host>:8001`（容器内固定 8000，与 env-editor 冲突所以走 bridge）。
- 多设备共享文本，停止输入 3 秒自动保存；`clipboard.db` 是单文件挂载，**必须先 `touch`**，否则 Docker 会建成目录。

### nginx-fancyindex（只读目录文件站）

- 访问 `http://<host>:6008`（容器内固定 80，bridge 映射到 6008，绕开宿主 80）。
- 主题与 `file.conf` 打进镜像，站点根固定为容器内 `/www`，默认只读挂载 `./video`，等于把媒体目录做成了可浏览的文件站。
- 防盗链默认关闭；`FANCYINDEX_ANTI_HOTLINK: "on"` 时用 `FANCYINDEX_ALLOWED_REFERERS` 配白名单（域名不合法会让容器启动即失败）。

### frps（内网穿透服务端）

- host 网络，`3699` 直通；隧道走 TCP `remotePort` 转发时只需要这一个端口。
- 运行配置在 `compose/frps/frps.toml`，首次启动由镜像里的 `/etc/frps/frps.toml` 模板生成（只有 `bindPort = 3699`），已有配置不会被覆盖。
- 要鉴权就在里面补：

```toml
bindPort = 3699
auth.method = "token"
auth.token = "换成你的密码"
```

- 按域名反代再加 `vhostHTTPPort = 80` / `vhostHTTPSPort = 443`。**默认没有 token，公网部署前务必补上。**

### frpc（客户端 + Web 管理页）

- 管理页 `http://<host>:7070`，host 网络下 `localIP` 可以直接写 `127.0.0.1` 反代宿主服务。
- 顶部三格填服务端地址 / 端口 / Token；隧道卡片逐条增删（`tcp`/`udp` 填远程端口，`http`/`https` 填域名）；「保存并重启」写回 `compose/frpc/frpc.toml`；右下角看最近 120 行日志。
- 首次启动若 `compose/frpc` 为空，会用内置模板生成 `frpc.toml`（`serverAddr = 127.0.0.1`，记得改）。
- **管理页零鉴权**，只适合局域网，不要把 7070 映射到公网。

### wxchat（企业微信代理）

- bridge 网络，宿主 `5999` → 容器 `80`；浏览器打开 `http://<host>:5999` 显示「微信代理搭建成功」即就绪。
- nginx 把 `/cgi-bin/*` 反代到 `qyapi.weixin.qq.com`，给 MoviePilot 之类的工具做固定出口；业务侧把企微 API 地址指向 `http://<host>:5999`。
- 想让业务侧不带端口号，把 `compose/wxchat.yaml` 的 `ports` 改成 `"80:80"`（先 `ss -ltnp | grep ':80 '` 确认宿主 80 空着）。

## 致谢

`qBittorrent` 参考 [gshang2017/docker](https://github.com/gshang2017/docker)，`nginx-fancyindex` 基于 [shiharuharu/docker-nginx-fancyindex](https://github.com/shiharuharu/docker-nginx-fancyindex) 与 [alehaa/nginx-fancyindex-flat-theme](https://github.com/alehaa/nginx-fancyindex-flat-theme)，Emby 破解方案参考 [amilys/embyserver](https://hub.docker.com/r/amilys/embyserver)，`nav` 基于 [Sun-Panel](https://github.com/hslr-s/sun-panel)，`frps`/`frpc` 的镜像布局参考 [stilleshan/frps](https://github.com/stilleshan/frps) 与 [stilleshan/frpc](https://github.com/stilleshan/frpc)（二进制来自 [fatedier/frp](https://github.com/fatedier/frp)），frps 默认配置模板与 frpc 的 Web 管理思路参考 [jackloves111/frps](https://github.com/jackloves111/frps)、[jackloves111/frpc](https://github.com/jackloves111/frpc)，`wxchat` 来自 [DDS-Derek/wxchat-Docker](https://github.com/DDS-Derek/wxchat-Docker)。
