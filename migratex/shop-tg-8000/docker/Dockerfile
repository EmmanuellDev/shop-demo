FROM python:3.12-slim

RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt \
 && pip uninstall -y pip setuptools wheel

COPY app/ ./app/
COPY migratex/shop-tg-8000/docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV SHOP_PORT=8000

EXPOSE 8000

ENTRYPOINT ["/entrypoint.sh"]
