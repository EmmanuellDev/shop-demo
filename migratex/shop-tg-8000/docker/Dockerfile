FROM python:3.12-slim

RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/shop-demo

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt \
 && pip uninstall -y pip setuptools wheel

COPY app/ ./app/
COPY scripts/ ./scripts/
RUN chmod +x ./scripts/price_check.sh \
 && chmod +x ./scripts/stock_report.sh

COPY migratex/shop-tg-8000/docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENV SHOP_PORT=8001

EXPOSE 8001

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD python -c "import urllib.request as u; u.urlopen('http://localhost:8001/health', timeout=3)"

ENTRYPOINT ["/entrypoint.sh"]
