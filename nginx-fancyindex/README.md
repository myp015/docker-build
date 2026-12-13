# nginx-fancyindex

基于 Nginx 和 ngx-fancyindex 的只读目录文件服务，内置中文主题。

## 项目修改

1. 集成 Nginx 配置和主题文件。
2. 主题进行了图标优化和系统汉化。
3. 使用 Docker 安装。

## 参考 GitHub 项目

- [自带 fancyindex 的 Docker 镜像](https://github.com/shiharuharu/docker-nginx-fancyindex)
- [Fancyindex 主题](https://github.com/alehaa/nginx-fancyindex-flat-theme)

## Docker Compose 安装（推荐）

在 `nginx-fancyindex` 目录中直接使用仓库内的 `docker-compose.yml`。默认使用当前目录下的 `www` 目录作为共享目录：

```bash
mkdir -p www
docker compose up -d
```

需要使用其他宿主机目录时，请直接修改 Compose 文件中的卷路径。不设置其他参数时，使用 `./www`：

```bash
docker compose config --quiet
docker compose up -d
docker compose ps
```

访问目录列表：

```text
http://127.0.0.1:6008/
```

常用命令：

```bash
# 查看实时日志
docker compose logs -f nginx-fancyindex

# 检查容器内 Nginx 配置
docker compose exec nginx-fancyindex nginx -t

# 停止并删除容器
docker compose down
```

Compose 使用镜像 `myp015/nginx-fancyindex:latest`，将主机 `6008` 端口映射到容器 `80` 端口，并以只读方式挂载 `/www`。主题文件和 Nginx 配置已经内置在镜像中，不需要额外挂载。`container_name` 固定为 `fancyindex`，同一台主机上不能同时创建同名容器。

## 防盗链配置

Compose 文件当前使用固定配置：防盗链默认关闭，白名单固定为 `example.com *.example.com`，其中多个白名单值使用空格分隔。需要修改防盗链开关或白名单时，请直接编辑 `docker-compose.yml` 中的 `environment` 配置，然后重新创建容器：

```yaml
environment:
  FANCYINDEX_ANTI_HOTLINK: "off"
  FANCYINDEX_ALLOWED_REFERERS: "example.com *.example.com"
```

将 `FANCYINDEX_ANTI_HOTLINK` 改为 `on` 后，目录页面仍可直接输入网址访问；但 `/www` 下的普通文件只有携带白名单 Referer 才能下载，无 Referer 或不在白名单中的 Referer 返回 `403`。白名单可以继续添加多个空格分隔的域名值，例如：

```yaml
FANCYINDEX_ALLOWED_REFERERS: "wp.ainas.cc *.wp.ainas.cc example.com"
```

开启后：

- `/` 和其他目录页面可以直接访问，不要求 Referer；
- `/www` 下的普通文件只有 `FANCYINDEX_ALLOWED_REFERERS` 中的域名 Referer 可以下载；
- 普通文件没有 Referer 或 Referer 不在白名单中时返回 `403`；
- `/theme/` 下的内置主题资源不受防盗链限制，否则目录页无法加载自身样式和脚本。

`example.com` 和 `*.example.com` 只是默认占位值，正式部署时必须替换为实际域名。白名单只接受域名模式（例如 `download.example.com`、`*.download.example.com` 或 `download.*`），不能使用 `none`、`blocked`、单独 `*` 或域名中间的通配符。白名单为空或格式非法时容器会直接启动失败，不会自动放行。防盗链仅检查 HTTP `Referer`，不等同于身份认证或访问控制；需要保护敏感文件时应使用鉴权、VPN 或其他安全措施。

默认配置已关闭防盗链。修改 Compose 文件中的固定值后，重新创建容器：

```bash
docker compose up -d --force-recreate
```

## Nginx 与 Fancyindex 配置

实际配置位于 [`file.conf`](file.conf)，主题路径为：

- `/theme/header.html`
- `/theme/footer.html`
- `/theme/`

主题文件在镜像内对应 `/usr/share/nginx/.theme/`。运行容器只需要挂载文件目录 `/www`，不需要额外挂载 theme；页面使用的 CSS、JS、字体和图片均已内置在镜像中，不依赖 CDN 或其他外部资源。主题中的 Font Awesome LESS/SCSS 源码、未压缩 CSS、OTF 字体和说明文件已移除。`ngx-fancyindex 0.6.0` 已移除 `fancyindex_name_length` 指令，因此配置中不能再使用它；复制旧版配置时请删除该指令，否则 `nginx -t` 会失败。目录内容从宿主机只读挂载到容器 `/www`。

## 等价的 Docker CLI 用法

如果不使用 Compose，可以直接运行：

```bash
docker run -d \
  --restart=always \
  --name="fancyindex" \
  -p 6008:80 \
  -v /path/to/your/www:/www:ro \
  myp015/nginx-fancyindex:latest
```
