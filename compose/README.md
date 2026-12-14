# compose —— 一个服务一个文件

13 份自包含的编排文件，**没有任何 `${VAR}` 变量**，端口、路径、开关全部写死。要改就直接改对应文件里的字符串，改完 `up -d` 生效（不是 `restart`）。

| 文件 | 服务 | 宿主端口 | 容器名 | 数据目录 |
|---|---|---|---|---|
| `dockerpilot.yaml` | Docker 可视化管理平台 | `20250` | `dockerpilot` | `../data/dockerpilot/config` |
| `dockertarupdater.yaml` | tar 镜像升级器 | `3006` | `dockertarupdater` | `../data/dockertarupdater` |
| `env-editor.yaml` | app.env 编辑器 | `8000` | `env-editor` | `../data/env-editor/config` |
| `open-copy.yaml` | 局域网共享剪贴板 | `8001` | `open-copy` | `../data/open-copy/clipboard.db` |
| `qbittorrent.yaml` | qBittorrent Enhanced Edition | `8989` / `6881` | `qbittorrent` | `../data/qbittorrent/config` |
| `emby.yaml` | Emby 增强版 | `8096` | `emby` | `../data/emby/config` |
| `nginx-fancyindex.yaml` | 只读目录文件站 | `6008` | `nginx-file` | —— |
| `nas-tools.yaml` | NAS-Tools | `3000` | `nas-tools` | `../data/nas-tools/config` |
| `nav.yaml` | Sun-Panel 导航页 | `3002` | `nav` | `../data/nav` |
| `frps.yaml` | frp 内网穿透服务端 | `3699` | `frps` | `../data/frps` |
| `frpc.yaml` | frp 客户端 + Web 管理页 | `7070` | `frpc` | `../data/frpc` |
| `wxchat.yaml` | 企业微信 API 代理 | `80` | `wxchat` | —— |
| `transmission.yaml` | BitTorrent 下载器（上游改名镜像） | `9091` / `51413` | `transmission` | `../data/transmission/config` |

## 用法

```bash
# 起单个（在 compose 目录里）
docker compose -f frps.yaml up -d

# 起单个（在仓库根目录，效果一样）
docker compose -f compose/frps.yaml up -d

# 跟日志 / 看状态 / 停掉
docker compose -f frps.yaml logs -f
docker compose -f frps.yaml ps
docker compose -f frps.yaml down

# 一次起多个（显式给同一个项目名，共享网络）
docker compose -p myp015 -f nav.yaml -f emby.yaml -f nas-tools.yaml up -d

# 全量 13 个（各自独立项目，互不干扰）
for f in *.yaml; do docker compose -f "$f" up -d; done
```

`../data` 是相对本目录解析的，即仓库根下的 `data/`。想换成绝对路径（NAS 上更直观）直接改，比如 `/volume1/docker/frps:/frp`。

## 注意

- 每份文件的 `name:` 是独立项目名（`myp015-<服务>`），所以 `down` / `pull` / `up` 只作用于自己，不会把其他服务当成 orphan 删掉。合并部署时用 `-p myp015` 统一成一个项目。
- `container_name` 全都写死，`docker logs emby`、`docker restart nav` 可以直接用。
- `open-copy.yaml` 的单文件挂载要求宿主文件先存在：`mkdir -p ../data/open-copy && touch ../data/open-copy/clipboard.db`。
- `transmission.yaml` 的账号密码写在 `USER` / `PASS`，只在首次生成 `settings.json` 时生效；`../watch` 目录下丢 `.torrent` 会自动开下，不需要就删掉那行挂载。
- `frpc.yaml` 要反代宿主机服务时，注释掉 `ports`、打开 `network_mode: host`。
- 各文件都没有设置 `logging`，容器日志走 Docker 默认的 `json-file` 且**不轮转**。想限制大小就在宿主机 `/etc/docker/daemon.json` 里全局配 `log-opts`，或在单个文件里补 `logging: {driver: json-file, options: {max-size: "10m", max-file: "3"}}`。
