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
| wxchat | 企业微信（微信代理）转发服务，纯 nginx 静态镜像 | `80` | `myp015/wxchat` | [src](https://github.com/myp015/docker-src/tree/main/wxchat) |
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

## Docker Compose 部署

部署文件在 `compose/` 目录下，**一个服务一个文件，共 13 个**。每份都自包含：镜像、端口、挂载、环境变量全部写死，**没有任何 `${VAR}` 变量，也不需要 `.env`**——想改端口或路径，直接编辑对应文件里的字符串。

| 文件 | 服务 | 宿主端口 | 容器名 |
|---|---|---|---|
| `compose/dockerpilot.yaml` | Docker 可视化管理平台 | `20250` | `dockerpilot` |
| `compose/dockertarupdater.yaml` | tar 镜像升级器 | `3006` | `dockertarupdater` |
| `compose/env-editor.yaml` | app.env 编辑器 | `8000` | `env-editor` |
| `compose/open-copy.yaml` | 局域网共享剪贴板 | `8001` | `open-copy` |
| `compose/qbittorrent.yaml` | qBittorrent EE | `8989` / `6881` | `qbittorrent` |
| `compose/emby.yaml` | Emby 增强版 | `8096` | `emby` |
| `compose/nginx-fancyindex.yaml` | 只读文件站 | `6008` | `nginx-file` |
| `compose/nas-tools.yaml` | NAS-Tools | `3000` | `nas-tools` |
| `compose/nav.yaml` | Sun-Panel 导航页 | `3002` | `nav` |
| `compose/frps.yaml` | frp 内网穿透服务端 | `3699` | `frps` |
| `compose/frpc.yaml` | frp 客户端 + Web 管理页 | `7070` | `frpc` |
| `compose/wxchat.yaml` | 企业微信代理 | `80` | `wxchat` |
| `compose/transmission.yaml` | BitTorrent 下载器（上游改名镜像） | `9091` / `51413` | `transmission` |

服务之间没有依赖，默认端口已互相错开，全起也不冲突。每份文件的 `name:` 是独立项目名（`myp015-<服务>`），单文件 `up` / `down` / `pull` 只作用于自己，不会把别的服务当 orphan 清掉。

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

### 3. 建好数据目录

所有容器的数据统一落在仓库根下的 `data/`（各文件里写的是 `../data/...`，相对 `compose/` 解析）。Docker 会自己建目录，但**单文件挂载必须先建文件**，否则会被建成目录导致容器起不来：

```bash
mkdir -p data/{dockerpilot/config,dockertarupdater,env-editor/config,qbittorrent/config,emby/config,nas-tools/config,nav/{conf,uploads,database},frps,frpc,transmission/config}
mkdir -p data/open-copy downloads media www watch
touch data/open-copy/clipboard.db
```

`data/` 是唯一需要备份的东西，`down` 掉容器不会动它。

### 4. 改端口 / 路径

没有 `.env` 了，直接编辑对应 yaml，改完必须 `docker compose -f xxx.yaml up -d`（`restart` 不会重读文件）：

```bash
vim compose/wxchat.yaml
```

| 想改什么 | 改哪里 |
|---|---|
| 宿主端口 | 该文件 `ports:` 左边，如 `"20250:20250"` → `"25000:20250"`（容器侧不动）。**DockerPilot 例外**：`APP_PORT` 要跟着一起改 |
| 数据落盘位置 | 该文件 `volumes:` 左边，如 `../data/emby/config` → `/volume1/docker/emby/config` |
| 媒体库 | `compose/emby.yaml` 的 `../media:/mnt/share1`，多库再加 `/mnt/share2` |
| 下载目录 | `compose/qbittorrent.yaml` 的 `../downloads:/video`（镜像内 `SavePath=/video`）；`compose/transmission.yaml` 的 `../downloads:/downloads` |
| transmission 账号 | `compose/transmission.yaml` 的 `USER` / `PASS`，只在首次生成配置时写入 |
| 文件站根目录 | `compose/nginx-fancyindex.yaml` 的 `../www:/www:ro` |
| 运行用户 | `qbittorrent.yaml` / `emby.yaml` 的 `UID`/`GID`；`nas-tools.yaml` 的 `PUID`/`PGID`（SSH 里 `id` 查看自己的） |
| 时区 | 每个文件的 `TZ: Asia/Shanghai` |
| Emby 海报轮播 | `compose/emby.yaml` 的 `EMBY_SWIPER: 1` → `0` |
| NAS-Tools 自动更新 | `compose/nas-tools.yaml` 的 `NASTOOL_AUTO_UPDATE: true` → `false` |
| 防盗链 | `compose/nginx-fancyindex.yaml` 的 `FANCYINDEX_ANTI_HOTLINK: "on"` + `FANCYINDEX_ALLOWED_REFERERS` 白名单 |
| env-editor 要编辑的目录 | `compose/env-editor.yaml` 的 `../data/env-editor/config:/config` 左边 |

**最容易冲突的是 `compose/wxchat.yaml` 的宿主 80 端口**，被占就改成 `"8080:80"`。

> 所有 `../` 都相对 `compose/` 目录解析（compose 以编排文件所在目录为项目目录），所以在仓库根还是 `compose/` 里执行结果一致。NAS 上想更直观可以直接写绝对路径。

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

不在 `compose/` 目录里执行也行，把路径写成 `-f compose/frps.yaml`；`../data` 始终相对 compose 文件解析，指向的都是仓库根下的 `data/`。

`container_name` 已经固定（`dockerpilot`、`emby`、`nav`…），所以 `docker ps`、`docker logs emby`、`docker restart nav` 都能直接用，不用加项目前缀。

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
- **emby** 更新后配置保留在 `data/emby/config`，但破解 patch 是构建期打进去的，换镜像即换版本。
- 想固定版本就改对应 yaml 里的 image tag，例如 `myp015/embyserver:4.10.3.0`，别一直用 `latest`。

### 8. 停 / 删 / 迁移

| 目的 | 命令（在 `compose/` 下） |
|---|---|
| 停掉但保留容器 | `docker compose -f emby.yaml stop` |
| 停掉并删除容器（**数据不动**） | `docker compose -f emby.yaml down` |
| 全部停掉 | `for f in *.yaml; do docker compose -f "$f" down; done` |
| 删除容器 + 数据 | `down` 后 `rm -rf ../data`（谨慎） |
| 改过的 yaml 生效 | `docker compose -f emby.yaml up -d`（`restart` 不会重读文件） |
| 看展开后的最终配置 | `docker compose -f emby.yaml config` |

迁移到另一台机器只需拷两样东西：

```bash
tar czf myp015-backup.tar.gz compose data
```

`media` / `downloads` 一般单独走硬盘拷贝。

### 9. 常见问题

**`Bind for 0.0.0.0:8000 failed: port is already allocated`**
宿主端口被占。改对应 yaml 里 `ports:` 的左边，改完必须 `docker compose -f xxx.yaml up -d`（不是 `restart`）。

**open-copy 起来了但连不上 / `clipboard.db` 变成了目录**
单文件挂载前文件必须存在。删掉那个目录，`touch data/open-copy/clipboard.db` 后重新 `up -d`。

**DockerPilot / DockerTarUpdater 报 `permission denied` 读 docker.sock**
非 root 用户跑 Docker 时，容器内也要有对应组权限。在服务里加（数字用 SSH 里 `stat -c '%g' /var/run/docker.sock` 的值）：

```yaml
    group_add:
      - "999"
```

**Emby / qBittorrent 生成的文件属主是 root**
`UID` / `GID`（nas-tools 是 `PUID` / `PGID`）没对上宿主用户。改对应 yaml 后 `docker compose -f xxx.yaml up -d --force-recreate`，再 `chown -R` 修一次已有文件。

**frps 报 `exec: "/frp/frps": no such file or directory`**
旧镜像把二进制放在 `/frp` 里，`-v ../data/frps:/frp` 一挂空目录就把它遮住了。`docker pull myp015/frps:latest` 再 `up -d` 即可（新镜像二进制在 `/usr/local/bin/frps`）。应急也可以只挂配置文件：`-v ../data/frps/frps.toml:/frp/frps.toml`。

**frpc 要反代宿主机上的服务**
容器内 `127.0.0.1` 指向容器自己。把 `compose/frpc.yaml` 的 `ports` 注释掉，打开 `network_mode: host`，管理页变成 `http://<host>:7070`。

**群晖上 `docker compose` 找不到命令**
DSM 的 Container Manager 只提供 `docker-compose`（v1），或者用「项目」功能逐个导入 `compose/*.yaml`（一个文件一个项目）。

**想改成别的项目名/容器前缀**
`container_name` 是写死的。改各文件顶部的 `name: myp015-xxx` 只影响网络与默认前缀，不影响容器名。

## 单容器运行

不想用 compose 就照下面单条跑，参数与 `compose/` 下对应的 yaml 完全一致。

### DockerPilot（Docker 可视化管理平台）

需要挂载 `docker.sock` 才能管理容器，配置与数据库落在 `/config`。

```bash
docker run -d \
  --name dockerpilot \
  --restart unless-stopped \
  -p 20250:20250 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v ./dockerpilot/config:/config \
  myp015/dockerpilot:latest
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
  myp015/dockertarupdater:latest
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
  myp015/qbittorrent:latest
```

版本由 `qBittorrent/Dockerfile` 里的 `QBITTORRENT_VER` / `QBITTORRENT_EE_VER` 决定，构建时打进 tag。

打开 `http://<host>:8989`，默认账号 **`admin` / `Abcd.1234`**。这个密码只在 `/config` 首次初始化时写入，已经跑过旧版本的要删掉 `config/qBittorrent/config/qBittorrent.conf` 再重启才会生效（或在「设置 → WebUI」里手动改）。镜像同时关掉了 `CSRFProtection`、`HostHeaderValidation`、`LocalHostAuth`，**暴露到公网前一定先改密码**。

### env-editor

```bash
docker run -d \
  --name env-editor \
  --restart unless-stopped \
  -p 8000:8000 \
  -v /path/to/config:/config \
  myp015/env-editor:latest
```

读取并编辑 `/config/app.env`，`descriptions.json` 提供 23 项配置的中文说明。

### open-copy

```bash
docker run -d \
  --name open-copy \
  --restart unless-stopped \
  -p 8000:8000 \
  -v ./open-copy/clipboard.db:/clipboard.db \
  myp015/open-copy:latest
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

与上游发行版的一处差异：**依赖补全**。`app/message/client/slack.py` 顶层 import `slack_sdk` / `slack_bolt`，但上游 `requirements.txt` 漏列，全新镜像会 `ModuleNotFoundError: No module named 'slack_sdk'` 直接崩。镜像里已补装这两个包（`requirements.txt` 与 `Dockerfile` 各加一份，构建期 import 校验兜底）。

`010-update` 与上游保持一致，未做改动。

### frps（内网穿透服务端）

镜像里是从 `fatedier/frp` 官方 release 取的原版二进制，装在 `/usr/local/bin/frps`；配置文件在 `/frp/frps.toml`，首次启动若挂载目录里没有就自动写入极简模板（只有 `bindPort = 3699`，取自 [jackloves111/frps](https://github.com/jackloves111/frps)），已有配置不会覆盖。

> `/frp` 是挂载点，**二进制不在里面**——早期镜像把 frps 放在 `/frp/frps`，一挂空目录就被遮住，启动报 `exec: "/frp/frps": no such file or directory`。现在 `docker pull myp015/frps:latest` 即可。

```bash
docker run -d \
  --name frps \
  --restart unless-stopped \
  -p 3699:3699 \
  -v ./frps:/frp \
  myp015/frps:latest
```

隧道走 TCP `remotePort` 转发时只需要 3699 一个端口。要加鉴权就在 `./frps/frps.toml` 里补：

```toml
bindPort = 3699
auth.method = "token"
auth.token = "换成你的密码"
```

要按域名反代再加 `vhostHTTPPort = 80` / `vhostHTTPSPort = 443` 并映射对应端口，或直接 `--network host`。**默认配置没有 token，公网部署前务必补上。**

### frpc（客户端 + Web 管理界面）

```bash
docker run -d \
  --name frpc \
  --restart unless-stopped \
  -p 7070:7070 \
  -v ./frpc:/frp \
  myp015/frpc:latest
```

浏览器打开 `http://<host>:7070`：

- 顶部三格填 **服务端地址 / 端口 / Token**（服务端没开 token 就留空）
- 隧道卡片逐条增删：`tcp`/`udp` 填远程端口，`http`/`https` 填自定义域名
- 「保存并重启」写回 `/frp/frpc.toml` 并让 supervisord 重启 frpc
- 右下「查看日志」看最近 120 行 frpc 输出

首次启动若 `/frp` 为空，会用内置模板生成 `frpc.toml`（`serverAddr = 127.0.0.1`，记得改）。反代本机服务时用 `--network host`，`localIP` 填 `127.0.0.1` 才能通。

> **管理页没有任何登录认证**，只适合局域网/内网使用，不要把 7070 映射到公网。

> 两个镜像 tag 与二进制版本一致（`:latest` 跟 `:v0.72.1` 这类），`docker inspect` 里的 `org.opencontainers.image.version` 可查实际版本。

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

### transmission（BT 下载器）

`myp015/transmission` 是 `lscr.io/linuxserver/transmission` 的改名镜像（工作流原样复制，digest 不变），因此参数、目录结构与上游文档完全一致。

```bash
docker run -d \
  --name transmission \
  --restart unless-stopped \
  -p 9091:9091 \
  -p 51413:51413 \
  -p 51413:51413/udp \
  -e TZ=Asia/Shanghai \
  -e PUID=1000 \
  -e PGID=1000 \
  -e USER=admin \
  -e PASS=Abcd.1234 \
  -v ./transmission/config:/config \
  -v ./downloads:/downloads \
  -v ./watch:/watch \
  myp015/transmission:latest
```

打开 `http://<host>:9091`，默认 `admin` / `Abcd.1234`（`USER`/`PASS` 只在首次生成 `settings.json` 时生效，之后以 WebUI 里改的为准）。`/watch` 目录丢 `.torrent` 会自动开始下载。升级镜像用 `docker compose -f transmission.yaml pull && up -d`，也可以在 Actions 里重跑 `transmission.yml` 同步上游新版。

## 致谢

`qBittorrent` 参考 [gshang2017/docker](https://github.com/gshang2017/docker)，`nginx-fancyindex` 基于 [shiharuharu/docker-nginx-fancyindex](https://github.com/shiharuharu/docker-nginx-fancyindex) 与 [alehaa/nginx-fancyindex-flat-theme](https://github.com/alehaa/nginx-fancyindex-flat-theme)，Emby 破解方案参考 [amilys/embyserver](https://hub.docker.com/r/amilys/embyserver)，`nav` 基于 [Sun-Panel](https://github.com/hslr-s/sun-panel)，`frps`/`frpc` 的镜像布局参考 [stilleshan/frps](https://github.com/stilleshan/frps) 与 [stilleshan/frpc](https://github.com/stilleshan/frpc)（二进制来自 [fatedier/frp](https://github.com/fatedier/frp)），frps 默认配置模板与 frpc 的 Web 管理思路参考 [jackloves111/frps](https://github.com/jackloves111/frps)、[jackloves111/frpc](https://github.com/jackloves111/frpc)，`wxchat` 来自 [DDS-Derek/wxchat-Docker](https://github.com/DDS-Derek/wxchat-Docker)。
