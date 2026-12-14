# compose —— 一个服务一个文件（13 份）

配置全部来自 `ainas.sh` 的生成逻辑：**没有 `${VAR}` 变量**，镜像、挂载、环境变量、网络模式全部写死。要改就直接改对应文件里的字符串，改完用 `up -d` 生效（`restart` 不会重读文件）。

## 目录约定

| 约定 | 宿主机位置 | 说明 |
|---|---|---|
| 配置根 `$d1` | `../<服务>` | 仓库根下每个服务一个同名目录（与 `compose/` 里的 yaml 同名：`nas-tools`、`qbittorrent`、`emby`…），配置/数据库/缓存都在里面，**唯一需要备份的东西** |
| 媒体根 `$d2` | `../video` | 下载、做种、媒体库，qbittorrent / transmission / nas-tools / emby 共用 |
| 相对路径基准 | `compose/` 目录 | 写的是 `../<服务>`、`../video`，相对 yaml 所在目录解析，实际落点就是仓库根，与在哪个路径执行命令无关 |

目录结构长这样（服务目录首次 `up` 后生成，已 gitignore）：

```
docker-build/
├── compose/                  # 只有 yaml 和这份说明
│   ├── nas-tools.yaml
│   ├── qbittorrent.yaml
│   └── ...
├── nas-tools/                ← nas-tools 的 /config
├── qbittorrent/              ← qbittorrent 的 /config（含 qBittorrent/data/BT_backup）
├── emby/                     ← emby 的 /config
├── transmission/config/      ← transmission 的 /config
├── nav/{conf,uploads,database}
├── env-editor/config/
├── open-copy/clipboard.db
├── dockerpilot/  dockertarupdater/
├── frps/  frpc/              ← 各自的 /frp（frps.toml / frpc.toml）
└── video/                    ← 所有服务的 /video（媒体与下载）
```

想换成 NAS 绝对路径（如 `/volume1/docker/nas-tools`、`/volume1/media`）直接把字符串替掉即可。

## 快速开始

```bash
# 1. 在仓库根建目录（Docker 会自动建子目录，但单文件挂载必须先建文件）
mkdir -p dockerpilot dockertarupdater emby env-editor/config frpc frps \
         nas-tools nav/{conf,uploads,database} open-copy qbittorrent \
         transmission/config video
touch open-copy/clipboard.db

# 2. 进 compose 起服务
cd compose
docker compose -f nas-tools.yaml up -d
docker compose -f qbittorrent.yaml up -d
docker compose -f transmission.yaml up -d

# 3. 全量 13 个（各自独立项目，互不干扰）
for f in *.yaml; do docker compose -f "$f" up -d; done
```

## 服务一览

| 文件 | 容器名 | 访问地址 | 配置目录 | 默认账号 |
|---|---|---|---|---|
| `dockerpilot.yaml` | `dockerpilot-20250` | `http://<IP>:20250` | `../dockerpilot` | —— |
| `dockertarupdater.yaml` | `dockertarupdater-3006` | `http://<IP>:3006` | `../dockertarupdater` | —— |
| `env-editor.yaml` | `env-editor-8000` | `http://<IP>:8000` | `../env-editor/config` | —— |
| `open-copy.yaml` | `open-copy-8001` | `http://<IP>:8001` | `../open-copy/clipboard.db` | —— |
| `qbittorrent.yaml` | `qbittorrent-8989` | `http://<IP>:8989` | `../qbittorrent` | `admin` / `Abcd.1234` |
| `transmission.yaml` | `transmission-9091` | `http://<IP>:9091` | `../transmission/config` | `admin` / `Abcd.1234` |
| `emby.yaml` | `emby-8096` | `http://<IP>:8096` | `../emby` | 首次向导创建 |
| `nas-tools.yaml` | `nas-tools-3000` | `http://<IP>:3000` | `../nas-tools` | 首次向导创建 |
| `nav.yaml` | `nav-3002` | `http://<IP>:3002` | `../nav/{conf,uploads,database}` | 首次向导创建 |
| `frps.yaml` | `frps-3699` | 无 Web 界面 | `../frps` | 无 token，公网部署前补 |
| `frpc.yaml` | `frpc-7070` | `http://<IP>:7070` | `../frpc` | **零鉴权**，别映射公网 |
| `wxchat.yaml` | `wxchat-5999` | `http://<IP>:5999` | 无 | —— |
| `nginx-fancyindex.yaml` | `nginx-fancyindex-6008` | `http://<IP>:6008` | 无（只读挂载 `../video`） | —— |

## 网络模式：10 个 host + 3 个 bridge

与 `ainas.sh` 一致，默认 `network_mode: host` —— 容器端口就是宿主端口，改端口等于改容器内监听端口（`QB_WEBUI_PORT`、`APP_PORT`、`WEB_PORT` 等），**不再有 `ports` 映射**。

下面三个服务走 bridge + 端口映射（容器内端口固定，宿主侧另给一个）：

| 服务 | 原因 | 处理 |
|---|---|---|
| `open-copy` | 内部固定 8000，与 `env-editor` 撞 | bridge，宿主 `8001:8000` |
| `nginx-fancyindex` | 内部固定 80，避开宿主 80 上的 Web Station / DSM | bridge，宿主 `6008:80` |
| `wxchat` | 内部固定 80，同上 | bridge，宿主 `5999:80` |

宿主端口占用总表（host 网络的端口就是容器端口，bridge 服务的「宿主侧」端口同样要空着）：

```
3000    nas-tools
3002    nav
3006    dockertarupdater
3699    frps
5999    wxchat（bridge 映射）
6008    nginx-fancyindex（bridge 映射）
6881    qbittorrent BT（tcp/udp）
7070    frpc Web
8000    env-editor
8001    open-copy（bridge 映射）
8096    emby
8989    qbittorrent WebUI
9091    transmission WebUI
51413   transmission BT（tcp/udp）
20250   dockerpilot
```

## 常用命令

```bash
cd compose

# 起 / 停 / 删（只作用于这一个服务）
docker compose -f emby.yaml up -d
docker compose -f emby.yaml stop
docker compose -f emby.yaml down

# 看状态 / 日志（容器名也可以直接用：docker logs -f emby-8096）
docker compose -f emby.yaml ps
docker compose -f emby.yaml logs -f --tail 100

# 改完 yaml 重载
docker compose -f emby.yaml up -d --force-recreate

# 全量操作
for f in *.yaml; do docker compose -f "$f" up -d; done
for f in *.yaml; do docker compose -f "$f" down; done

# 合并成一个项目（共享网络、统一 down），切换前先按单文件 down 掉旧的
docker compose -p myp015 -f nav.yaml -f emby.yaml -f nas-tools.yaml up -d
```

## 逐服务要点

- **nas-tools** 代码在容器启动时从 `REPO_URL` 拉取，`NASTOOL_AUTO_UPDATE: true` 时每次启动都会更新；`/BT_backup` 直接复用 `qbittorrent/qBittorrent/data/BT_backup`，所以 qbittorrent 的 `config` 必须整目录挂在 `../qbittorrent`，不能只挂 `config` 子目录。
- **qbittorrent** `QB_EE_BIN: "false"` 用标准版，改 `true` 走 Enhanced Edition；`QB_TRACKERS_LIST_URL` 在启动时拉取 tracker 列表。
- **transmission** `TRANSMISSION_WEB_HOME=/config/web` 指向自定义 WebUI，把 `transmission-web-control` 解到 `transmission/config/web`；目录不存在会自动回落内置界面。下载目录进 WebUI 后改成 `/video`。
- **emby** `privileged: true` + `UID/GID/GIDLIST=0`（与 ainas 一致）；需要核显硬解就打开注释里的 `/dev/dri`。媒体根挂的是 `../video`。
- **nav** 三个目录都在 `nav/` 下，备份这一个目录即可。
- **frps / frpc** 首次启动会在 `frps/`、`frpc/` 生成配置文件；frpc 是 host 网络，`localIP` 可以直接写 `127.0.0.1`。
- **wxchat** bridge，宿主 `5999` → 容器 `80`（`http://<IP>:5999`）；要让业务侧不写端口就改 `ports` 为 `"80:80"`（宿主 80 得空着）。
- **open-copy / nginx-fancyindex** 保持 bridge，端口映射见上表；`clipboard.db` 必须先 `touch`。

## 从旧结构迁移（配置搬到仓库根）

新旧结构只差一层目录，两种来源都一条命令搬完：

```bash
cd docker-build

# A. 上一版把配置放在 docker/<服务>：原地去掉 docker/ 这层
for d in docker/*/; do mv "$d" "$(basename "$d")"; done
mv docker/open-copy/clipboard.db open-copy/ 2>/dev/null   # 单文件也搬
rmdir docker 2>/dev/null

# B. 如果数据已经落在 compose/<服务>（更早一版），搬回仓库根
for d in compose/*/; do mv "$d" "$(basename "$d")"; done

# 媒体与下载：若之前是 compose/video 也搬回仓库根
[ -d compose/video ] && mv compose/video video

# 搬完重新 up，确认挂载指向新位置
cd compose && for f in *.yaml; do docker compose -f "$f" up -d; done
docker inspect -f '{{.Name}} {{range .Mounts}}{{.Source}} {{end}}' emby-8096
```

`transmission/config`、`env-editor/config`、`nav/{conf,uploads,database}` 这几个子路径在整目录搬迁后自动对上，不用单独处理。

## 故障排查

**`Error starting userland proxy: listen tcp4 0.0.0.0:8989: bind: address already in use`**
host 网络下端口被宿主机其他程序占了（群晖常见 80、8080、5000）。`netstat -tlnp | grep 8989` 找出占用者，再改对应服务的端口变量。

**`network_mode: host` 下改了 `ports` 没生效**
host 网络忽略 `ports`，必须删掉它并改容器内的监听端口变量。

**nas-tools 起不来 / 卡在更新**
`NASTOOL_AUTO_UPDATE: false` 可跳过启动更新；`REPO_URL` 必须是可访问的 gitee 仓库，否则 010-update 会反复重试。

**qbittorrent 能看到种子但 nas-tools 里没有**
`../qbittorrent:/config` 这行被改成了 `../qbittorrent/config:/config`，导致 `/BT_backup` 路径对不上。

**容器起来是空的 / 配置没落地**
`../` 相对的是 **compose 文件所在目录**（即 `compose/`），所以 `../emby` 就是仓库根的 `emby/`。在仓库根写 `docker compose -f compose/emby.yaml up -d` 也一样，不用改路径。

**`docker compose` 报名字冲突**
先在 `-p myp015` 的项目里 `down`，再按单文件 `up`；同一个 `container_name` 不能属于两个项目。

**群晖 Container Manager 里看不到这些项目**
Container Manager 的「项目」只认它自己创建的项目。用 SSH 执行上面的 `docker compose` 命令，或在「项目 → 新增 → 创建 docker-compose.yml」里逐个粘贴单个文件的内容。
