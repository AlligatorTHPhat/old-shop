"""Exercise real HTTP uploads, metadata search and cleanup using demo accounts."""

import argparse
import base64
import json
import subprocess
import tempfile
import time
import uuid
from pathlib import Path

import httpx


def smoke(base_url="http://backend:8000"):
    with tempfile.TemporaryDirectory(prefix="polyglot-smoke-") as directory:
        path = Path(directory) / "probe.mp4"
        subprocess.run(
            [
                "ffmpeg",
                "-v",
                "error",
                "-f",
                "lavfi",
                "-i",
                "color=c=black:s=32x32:r=5",
                "-t",
                "0.4",
                "-c:v",
                "libx264",
                "-pix_fmt",
                "yuv420p",
                "-movflags",
                "+faststart",
                str(path),
            ],
            check=True,
            timeout=30,
        )
        video = path.read_bytes()
    png = base64.b64decode(
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aS1cAAAAASUVORK5CYII="
    )
    word = "polyglotprobe" + uuid.uuid4().hex
    with httpx.Client(base_url=base_url, timeout=40) as client:
        deadline = time.monotonic() + 60
        while True:
            try:
                if client.get("/api/v1/categories").status_code == 200:
                    break
            except httpx.TransportError:
                pass
            assert time.monotonic() < deadline, "Backend readiness timed out"
            time.sleep(1)

        def expect(method, url, code=200, **kwargs):
            response = client.request(method, url, **kwargs)
            assert response.status_code == code, (method, url, response.status_code, response.text[:300])
            return response.json() if response.content else None

        def login(logical):
            response = expect(
                "POST",
                "/api/v1/auth/login",
                data={"username": f"bucket{logical}@example.com", "password": "BucketDemo123!"},
            )
            return {"Authorization": "Bearer " + response["access_token"]}

        seller = login(3)
        admin = login(1)
        request_key = str(uuid.uuid4())
        uploads = [("files", ("probe.png", png, "image/png")), ("video_file", ("probe.mp4", video, "video/mp4"))]
        body = {
            "category_id": "1",
            "title": "Polyglot smoke fixture",
            "price": "100000",
            "quantity": "2",
            "dimensions": "20 x 10 x 5 cm",
            "condition_rating": "8",
        }
        headers = {**seller, "Idempotency-Key": request_key}
        product = expect("POST", "/api/v1/products", 201, headers=headers, data=body, files=uploads)
        pid = product["product_id"]
        try:
            replay = expect("POST", "/api/v1/products", 201, headers=headers, data=body, files=uploads)
            assert replay["product_id"] == pid and replay["video_url"] == product["video_url"]
            expect("POST", f"/api/v1/products/{pid}/status", headers=admin, json={"new_status": 1})
            image = product["product_images"][0]
            assert client.get(image["image_url"]).content == png
            assert client.head(product["video_url"]).status_code == 200
            part = client.get(product["video_url"], headers={"Range": "bytes=0-31"})
            assert part.status_code == 206 and part.content == video[:32]
            deadline = time.monotonic() + 60
            while expect("GET", f"/api/v1/products/{pid}")["metadata_status"] != "available":
                assert time.monotonic() < deadline, "Product Mongo projection timed out"
                time.sleep(1)
            expect(
                "PUT",
                f"/api/v1/products/{pid}/images/metadata",
                headers=seller,
                json=[{"image_id": image["image_id"], "caption": word}],
            )
            deadline = time.monotonic() + 60
            while not any(
                row["image_id"] == image["image_id"]
                for row in expect("GET", "/api/v1/images/search", params={"q": word})["items"]
            ):
                assert time.monotonic() < deadline, "Graph metadata projection timed out"
                time.sleep(1)
            expect("DELETE", f"/api/v1/products/{pid}/images/{image['image_id']}", 204, headers=seller)
            expect(
                "PUT",
                f"/api/v1/products/{pid}/listing",
                headers=seller,
                data={"details": json.dumps({"video_url": None})},
            )
            deadline = time.monotonic() + 60
            while any(client.head(url).status_code != 404 for url in (image["image_url"], product["video_url"])):
                assert time.monotonic() < deadline, "Unreferenced media cleanup timed out"
                time.sleep(1)
            return {
                "result": "PASS",
                "product_id": pid,
                "idempotency": True,
                "minio_uploads": True,
                "graph_search": True,
                "image_video_cleanup": True,
            }
        finally:
            expect("DELETE", f"/api/v1/products/{pid}", 204, headers=seller)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base-url", default="http://backend:8000")
    print(json.dumps(smoke(parser.parse_args().base_url)))
