# shop-demo

A tiny FastAPI product API used to test MigrateX end to end. It runs on two EC2
instances behind an Application Load Balancer, as a systemd service on port 8000.

- `GET /`, `GET /health`, `GET /products`, `GET /products/{id}`
- Test hooks: `GET /slow?ms=500` (latency), `GET /error` (always 500)

Install on Amazon Linux 2023: `sudo scripts/install.sh`.
Run locally: `python3 -m venv .venv && .venv/bin/pip install -r requirements.txt && scripts/start.sh`.
