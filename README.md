# docker-build

**只放构建流水线的公开仓库**。每条工作流在 Actions 页面手动触发，从私有库 [myp015/docker-src](https://github.com/myp015/docker-src) checkout 构建上下文（`src/`），产出 `linux/amd64` + `linux/arm64` 双架构镜像推到 Docker Hub。

源码、部署编排（`compose/`）与安装说明都在 [myp015/docker-src](https://github.com/myp015/docker-src)：

- 改源码 → 推 docker-src
- 构建镜像 → 本仓库 Actions 选工作流 → Run workflow
- 部署容器 → `git clone https://github.com/myp015/docker-src.git && cd docker-src && cd compose`，详见那边的 README

> 为什么拆开：公开仓库的 Actions 分钟数不占私有额度，双架构构建很吃时间；源码与部署放私有库，那边不跑任何流水线。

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
└── README.md
```

`src/` 只在 workflow 运行时由 [docker-src](https://github.com/myp015/docker-src) checkout 出来，不是本仓库的内容。
