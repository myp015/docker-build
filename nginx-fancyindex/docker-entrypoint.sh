#!/bin/sh
set -eu

anti_hotlink=${FANCYINDEX_ANTI_HOTLINK-off}
allowed_referers=${FANCYINDEX_ALLOWED_REFERERS-example.com *.example.com}
config=/etc/nginx/anti-hotlink-location.conf

case "$anti_hotlink" in
    off)
        printf '%s\n' '# 防盗链已关闭。' > "$config"
        ;;
    on)
        set -f
        old_ifs=$IFS
        IFS=' '
        referer_count=0
        printf '%s' 'valid_referers' > "$config"
        # 禁止路径名展开，但保留空格分隔的域名列表。
        # shellcheck disable=SC2086
        for referer in $allowed_referers; do
            case "$referer" in
                ''|none|blocked|*[!A-Za-z0-9.*-]*)
                    IFS=$old_ifs
                    printf '%s\n' "非法的白名单域名: $referer" >&2
                    exit 1
                    ;;
                \*.*)
                    suffix=${referer#*.}
                    case "$suffix" in
                        ''|*[!A-Za-z0-9.-]*)
                            IFS=$old_ifs
                            printf '%s\n' "非法的白名单域名: $referer" >&2
                            exit 1
                            ;;
                    esac
                    ;;
                *.\*)
                    prefix=${referer%.*}
                    case "$prefix" in
                        ''|*[!A-Za-z0-9.-]*)
                            IFS=$old_ifs
                            printf '%s\n' "非法的白名单域名: $referer" >&2
                            exit 1
                            ;;
                    esac
                    ;;
                *\**)
                    IFS=$old_ifs
                    printf '%s\n' "非法的白名单域名: $referer" >&2
                    exit 1
                    ;;
            esac
            printf ' %s' "$referer" >> "$config"
            referer_count=$((referer_count + 1))
        done
        IFS=$old_ifs

        [ "$referer_count" -gt 0 ] || {
            printf '%s\n' 'FANCYINDEX_ALLOWED_REFERERS 不能为空。' >&2
            exit 1
        }

        printf ';\nif ($invalid_referer) { return 403; }\n' >> "$config"
        ;;
    *)
        printf '%s\n' 'FANCYINDEX_ANTI_HOTLINK 只能设置为 on 或 off。' >&2
        exit 1
        ;;
esac

nginx -t
exec "$@"
