"""Shop demo: a tiny product API that runs on EC2 before containers."""

import os
import socket
import time

from fastapi import FastAPI, HTTPException

app = FastAPI(title="shop-demo")

PRODUCTS = [
    {"id": 1, "name": "Coffee mug", "price": 12.5},
    {"id": 2, "name": "Notebook", "price": 4.0},
    {"id": 3, "name": "Desk lamp", "price": 29.9},
]


@app.get("/")
def index() -> dict:
    return {"service": "shop-demo", "host": socket.gethostname(), "version": os.getenv("SHOP_VERSION", "ec2")}


@app.get("/health")
def health() -> dict:
    return {"status": "ok"}


@app.get("/products")
def products() -> list[dict]:
    return PRODUCTS


@app.get("/products/{product_id}")
def product(product_id: int) -> dict:
    for item in PRODUCTS:
        if item["id"] == product_id:
            return item
    raise HTTPException(status_code=404, detail="Product not found")


@app.get("/slow")
def slow(ms: int = 500) -> dict:
    """Test hook: answer after `ms` milliseconds (max 10 s) to raise latency."""
    time.sleep(min(ms, 10_000) / 1000)
    return {"slept_ms": ms}


@app.get("/error")
def error() -> dict:
    """Test hook: always 500, to trip the 5xx health check during Cutover."""
    raise HTTPException(status_code=500, detail="Forced error for testing")
