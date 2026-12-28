FROM nginx:1.30-alpine

RUN apk upgrade --no-cache

COPY migratex/shop-tg-8000/docker/sidecars/nginx/shop.conf /etc/nginx/conf.d/shop.conf
