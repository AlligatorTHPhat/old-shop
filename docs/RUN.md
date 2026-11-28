# KHỞI ĐỘNG DỰ ÁN #

## MÁY B ##

```
cd ~/oldshop-bucket-demo/deploy
```

```
dcb() {
  docker compose \
    --env-file "$HOME/oldshop-bucket-demo/deploy/.env.bucket-ab-b" \
    -f "$HOME/oldshop-bucket-demo/deploy/docker-compose.bucket-ab-b.yml" \
    "$@"
}
```

```
dcb config --quiet && echo "Compose configuration: OK"
```

```
dcb up -d --wait --wait-timeout 180 site-b
```

```
dcb ps --all
```

## MÁY A ##

```
cd ~/Documents/Project/Epic-Ecommerce-FastAPI-main
```

```
dca() {
  docker compose \
    --env-file deploy/.env.bucket-ab-a \
    -f deploy/docker-compose.bucket-ab-a.yml \
    --profile app \
    --profile tools "$@"
}
```

```
python3 -c "
import socket
with socket.create_connection(('192.168.56.101', 57632), timeout=5):
    print('Site B connection: OK')
"
```

```
dca up -d --wait --wait-timeout 240 \
  core site-a mongo neo4j
```

```
dca up -d --wait --wait-timeout 240 \
  backend worker frontend
```

```
dca ps --all
```

```
curl -fsS http://localhost:57680/health
echo
```

```
curl -fsS http://localhost:57680/health/ready
echo
```

```
curl -fsS http://localhost:57680/health/ready
echo
```

```
dca exec -T backend python -m scripts.graph status
```

```
dca logs --tail=30 worker
```

## Khởi động stack A ##
test  Postgre SQL Replication, MongoDB Replica Set, MinIO, ETL và Indexing

```
dc() {
  docker compose \
    --env-file deploy/.env.data \
    -f deploy/docker-compose.distributed.yml \
    -f deploy/docker-compose.gui.yml \
    --profile resilience "$@"
}
```

```
dc up -d --wait --wait-timeout 240
```

```
dc ps --all
```

```
python3 deploy/scripts/check-data-stack.py --resilience --day6
```

```
dc exec -T etl-worker python -m etl.run status
```

## Lệnh sử dụng hằng ngày

```
dca stop -t 60 frontend backend worker
dca stop -t 60
dc stop -t 60 frontend backend etl-worker
dc stop -t 60
```

```
dcb stop -t 60
```

```
dcb up -d --wait --wait-timeout 180 site-b
dcb ps --all
```

```
dca up -d --wait --wait-timeout 240 \
  core site-a mongo neo4j

dca up -d --wait --wait-timeout 240 \
  backend worker frontend

dca ps --all
```

```
dc up -d --wait --wait-timeout 240
```

## TẮT MÁY A ##

```
dca() {
  docker compose \
    --env-file deploy/.env.bucket-ab-a \
    -f deploy/docker-compose.bucket-ab-a.yml \
    --profile app \
    --profile tools "$@"
}
```

```
dca() {
  docker compose \
    --env-file deploy/.env.bucket-ab-a \
    -f deploy/docker-compose.bucket-ab-a.yml \
    --profile app \
    --profile tools "$@"
}
```

```
dca ps --all
dc ps --all
```

```
dca exec -T backend python -m scripts.graph status
```

```
dc exec -T etl-worker python -m etl.run status
```

```
dca stop -t 60 frontend backend worker
```

```
dca stop -t 60
```

```
dc stop -t 60 frontend backend etl-worker
```

```
dc stop -t 60
```

```
docker compose ls --all
```

```
docker ps
```

```
docker ps -a --filter name=oldshop \
  --format "table {{.Names}}\t{{.Status}}"
```

## TẤT MÁY B ##

```
dcb() {
  docker compose \
    --env-file "$HOME/oldshop-bucket-demo/deploy/.env.bucket-ab-b" \
    -f "$HOME/oldshop-bucket-demo/deploy/docker-compose.bucket-ab-b.yml" \
    "$@"
}
```

```
dcb ps --all
```

```
dcb stop -t 60
```

```
dcb ps --all
docker ps
```

