#!/bin/sh
set -eu

image=${1:?用法: smoke.sh IMAGE}
# 期望的 nginx 包版本，默认与 Dockerfile 的 ARG 一致；CI 通过 env 传入
nginx_version=${NGINX_VERSION:-1.30.9-r0}
container="nginx-fancyindex-smoke-$$"
fixture=$(mktemp -d)
index_file=$(mktemp)
allowed_file=$(mktemp)
blocked_file=$(mktemp)
chmod 755 "$fixture"
port=""

cleanup() {
    docker rm -f "$container" >/dev/null 2>&1 || true
    rm -rf "$fixture" "$index_file" "$allowed_file" "$blocked_file"
}
trap cleanup EXIT

mkdir -p "$fixture/subdir"
printf 'smoke test\n' > "$fixture/smoke.txt"
printf 'nested smoke test\n' > "$fixture/subdir/nested.txt"

docker run --rm -e EXPECTED_NGINX_VERSION="$nginx_version" "$image" sh -ec '
    nginx -v 2>&1 | grep -F "nginx/${EXPECTED_NGINX_VERSION%%-*}"
    nginx -t
    nginx -T 2>&1 | grep -F "ngx_http_fancyindex_module.so"
    apk info -e -v nginx | grep -Fx "nginx-$EXPECTED_NGINX_VERSION"
    apk info -e -v nginx-mod-http-fancyindex | grep -Fx "nginx-mod-http-fancyindex-$EXPECTED_NGINX_VERSION"
'

# 使用随机主机端口，避免本地和 CI 运行相互冲突。
docker run -d --name "$container" -p 127.0.0.1::80 \
    -v "$fixture:/www:ro" "$image" >/dev/null
port=$(docker port "$container" 80/tcp | sed 's/.*://')

url="http://127.0.0.1:$port"
for attempt in 1 2 3 4 5; do
    if curl --fail --silent "$url/" > "$index_file"; then
        break
    fi
    [ "$attempt" -eq 5 ] && exit 1
    sleep 1
done

grep -F 'smoke.txt' "$index_file" >/dev/null
curl --fail --silent "$url/smoke.txt" >/dev/null
curl --fail --silent "$url/subdir/nested.txt" >/dev/null

for asset in \
    /theme/header.html \
    /theme/footer.html \
    /theme/bootstrap.min.css \
    /theme/font-awesome/css/font-awesome.min.css \
    /theme/font-awesome/fonts/fontawesome-webfont.woff2 \
    /theme/lightbox.min.css \
    /theme/theme.css \
    /theme/js/breadcrumbs.js \
    /theme/js/list.js \
    /theme/js/lightbox-plus-jquery.min.js \
    /theme/favicon.ico \
    /theme/images/close.png \
    /theme/images/loading.gif \
    /theme/images/next.png \
    /theme/images/prev.png; do
    curl --fail --silent --show-error "$url$asset" >/dev/null
done

# 主题资源不受防盗链规则限制；开启防盗链后目录可直达，普通文件只接受白名单 Referer。
docker rm -f "$container" >/dev/null
docker run -d --name "$container" -p 127.0.0.1::80 \
    -e FANCYINDEX_ANTI_HOTLINK=on \
    -e 'FANCYINDEX_ALLOWED_REFERERS=allowed.example.com *.allowed.example.com' \
    -v "$fixture:/www:ro" "$image" >/dev/null
port=$(docker port "$container" 80/tcp | sed 's/.*://')
url="http://127.0.0.1:$port"

for attempt in 1 2 3 4 5; do
    if curl --fail --silent "$url/" > "$allowed_file"; then
        break
    fi
    [ "$attempt" -eq 5 ] && exit 1
    sleep 1
done
grep -F 'smoke.txt' "$allowed_file" >/dev/null
curl --fail --silent "$url/subdir/" >/dev/null
curl --fail --silent -H 'Referer: https://allowed.example.com/download' \
    "$url/smoke.txt" >/dev/null
curl --fail --silent -H 'Referer: https://sub.allowed.example.com/download' \
    "$url/subdir/nested.txt" >/dev/null

if curl --silent --output "$blocked_file" --write-out '%{http_code}' "$url/smoke.txt" | grep -Fx 403 >/dev/null; then
    :
else
    printf '%s\n' '无 Referer 文件请求未被严格防盗链拒绝。' >&2
    exit 1
fi

if curl --silent --output "$blocked_file" --write-out '%{http_code}' "$url/subdir/nested.txt" | grep -Fx 403 >/dev/null; then
    :
else
    printf '%s\n' '无 Referer 嵌套文件请求未被严格防盗链拒绝。' >&2
    exit 1
fi

if curl --silent --output "$blocked_file" --write-out '%{http_code}' \
    -H 'Referer: https://blocked.example.net/' "$url/smoke.txt" | grep -Fx 403 >/dev/null; then
    :
else
    printf '%s\n' '非白名单 Referer 文件请求未被严格防盗链拒绝。' >&2
    exit 1
fi

if curl --silent --output "$blocked_file" --write-out '%{http_code}' \
    -H 'Referer: https://allowed.example.com.evil.test/' "$url/subdir/nested.txt" | grep -Fx 403 >/dev/null; then
    :
else
    printf '%s\n' '相似但非白名单 Referer 文件请求未被严格防盗链拒绝。' >&2
    exit 1
fi

curl --fail --silent --show-error "$url/theme/header.html" >/dev/null

for invalid_referers in '' '*' 'foo*bar.example.com'; do
    if docker run --rm \
        -e FANCYINDEX_ANTI_HOTLINK=on \
        -e "FANCYINDEX_ALLOWED_REFERERS=$invalid_referers" \
        "$image" >/dev/null 2>&1; then
        printf '%s\n' "非法白名单未导致启动失败: $invalid_referers" >&2
        exit 1
    fi
done
