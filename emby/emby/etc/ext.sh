#!/bin/sh
# ===================================================================
# Emby 前端增强开关（复刻 amilys /config/config/ext.sh 机制）
#
# 每次容器启动、启动 EmbyServer 之前运行（由 /etc/services.d/emby-server/run 调用）：
#   1) /config/config/ext.sh 不存在 → 用内置模板生成（之后手动编辑它）
#   2) source 它：读入开关变量，同时执行里面写着的自定义命令（兼容 amilys 用法）
#   3) 按最终开关生成 /system/dashboard-ui/ext-flags.json
#      前端脚本（swiper_v2/home-swiper.js）启动前 fetch 它，决定是否注入
#
# 优先级：环境变量 > /config/config/ext.sh > 默认启用
# 生效：改完重启容器，浏览器 Ctrl+F5
# ===================================================================

CONF=/config/config/ext.sh
FLAGS=/system/dashboard-ui/ext-flags.json

mkdir -p /config/config

# ---- 1) 首次启动生成配置模板 ----
if [ ! -f "$CONF" ]; then
  cat > "$CONF" <<'EOF'
#!/bin/sh
# Emby 前端增强开关（容器每次启动执行；改完重启容器 → 浏览器 Ctrl+F5 生效）
#
# 写法：每项 1=启用，0=关闭

## 首页自定义海报轮播（swiper_v2：大图轮播 + 隐藏原生“我的媒体”）
## 0 = 关闭，首页恢复 Emby 官方列表样式
EMBY_SWIPER=1

## ---- 下面可自行添加命令（容器每次启动执行，兼容 amilys ext.sh 用法）----
## 例：固定 TMDB 解析地址
#echo -e "13.226.210.20     api.themoviedb.org" >> /etc/hosts
EOF
  echo "[ext] 已生成配置模板 $CONF（默认全部启用）"
fi

# ---- 2) 读入配置（环境变量优先，source 后回填）----
ENV_SWIPER="${EMBY_SWIPER:-}"
. "$CONF" || true
[ -n "$ENV_SWIPER" ] && EMBY_SWIPER="$ENV_SWIPER"

normalize() {
  v="$(printf '%s' "$1" | tr -d '[:space:]')"
  case "$v" in
    0|false|False|FALSE|no|No|NO|off|Off|OFF) echo false ;;
    *) echo true ;;
  esac
}

# ---- 3) 生成前端开关文件 ----
SWIPER_FLAG="$(normalize "${EMBY_SWIPER:-1}")"

printf '{"swiper": %s}\n' "$SWIPER_FLAG" > "$FLAGS" || \
  echo "[ext] 警告：写入 $FLAGS 失败，前端将按默认（启用）处理"

echo "[ext] 首页自定义海报轮播 swiper=$SWIPER_FLAG  (EMBY_SWIPER=${EMBY_SWIPER:-1})"
