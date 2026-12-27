FROM python:3.12-slim

RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt \
 && pip uninstall -y pip setuptools wheel

COPY app/ ./app/
COPY scripts/start.sh ./scripts/start.sh
COPY migratex/shop-tg-8000/docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh /app/scripts/start.sh

RUN useradd -r -u 1001 -s /sbin/nologin appuser
USER appuser

ENV SHOP_PORT=8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD python -c "import urllib.request as u; u.urlopen('http://localhost:8000/health', timeout=3)"

EXPOSE 8000

ENTRYPOINT ["/entrypoint.sh"]
