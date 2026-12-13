# 仅构建最终镜像所需资源树，运行时阶段只保留一个 COPY 层。
FROM scratch AS assets

COPY file.conf /out/etc/nginx/http.d/file.conf
COPY .theme /out/usr/share/nginx/.theme
COPY --chmod=755 docker-entrypoint.sh /out/usr/local/bin/docker-entrypoint.sh

FROM alpine:3.24@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

ARG NGINX_VERSION=1.30.7-r0
ARG FANCYINDEX_VERSION=0.6.0

LABEL org.opencontainers.image.title="nginx-fancyindex" \
      org.opencontainers.image.description="Nginx directory listing with fancyindex" \
      org.opencontainers.image.version="nginx-${NGINX_VERSION}-fancyindex-${FANCYINDEX_VERSION}"

RUN apk add --no-cache \
        "nginx=${NGINX_VERSION}" \
        "nginx-mod-http-fancyindex=${NGINX_VERSION}" \
    && sed -i "s/^user nginx;/user root;/" /etc/nginx/nginx.conf \
    && ln -sf /dev/stdout /var/log/nginx/access.log \
    && ln -sf /dev/stderr /var/log/nginx/error.log \
    && rm -rf /etc/nginx/http.d/* \
    && mkdir -p /www /usr/share/nginx/.theme

WORKDIR /www

COPY --from=assets /out/ /

RUN printf '%s\n' '# 防盗链默认关闭。' > /etc/nginx/anti-hotlink-location.conf \
    && nginx -t

EXPOSE 80
VOLUME ["/www"]

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD ["/usr/sbin/nginx", "-g", "daemon off;"]
