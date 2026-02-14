# n8n VPS – Commands & Deployment

Reference for deployment scripts, Docker, and n8n commands.

---

## Deployment scripts

Deploy and manage n8n from your **local machine** via SSH. Scripts read `deploy.config` (copy from `deploy.config.example`).

### One-time setup

1. **Copy and edit config:**
   ```bash
   cp deploy.config.example deploy.config
   # Edit deploy.config: SERVER, USER, PORT, REMOTE_DIR, N8N_URL
   ```

2. **Copy and edit environment:**
   ```bash
   cp .env.example .env
   # Edit .env: Postgres credentials, n8n auth, domain, timezone, encryption key, JWT secret
   ```

3. **Required on server:** `docker-compose.yml`, a `custom/` folder with a `Dockerfile` (see `deploy.sh` checks). The deploy script will create `REMOTE_DIR` and install Docker/Compose if missing.

### Deploy (upload + build + start)

From the project root (where `deploy.config` and `deploy.sh` live):

```bash
./deploy.sh
```

This will:

- Check for `docker-compose.yml`, `.env`, and `custom/` (with Dockerfile)
- SSH to the server, update system, install Docker and Docker Compose v2 if needed, create `REMOTE_DIR`
- Upload `docker-compose.yml`, `.env`, and `custom/` to the server
- On server: `docker compose down` → remove old `n8n-n8n:latest` → `docker compose build --no-cache` → `docker compose up -d`
- Print container status, recent logs, and test `N8N_URL`

### Health check

```bash
./health-check.sh
```

Uses `N8N_URL` from `deploy.config`; if the response is not 200/302, prints recent server logs.

### View logs (live)

```bash
./view-logs.sh
```

SSH into the server and run `docker compose logs -f` in `REMOTE_DIR`. Use Ctrl+C to exit.

### Config files

| File | Purpose |
|------|--------|
| `deploy.config` | **Required** for scripts. Copy from `deploy.config.example`. Set `SERVER`, `USER`, `PORT`, `REMOTE_DIR`, `N8N_URL`, and local paths. |
| `deploy.config.example` | Template for `deploy.config`. |
| `.env` | **Required** for compose. Copy from `.env.example`. Postgres DB/user/password, n8n basic auth, domain, timezone, encryption key, JWT secret. |
| `.env.example` | Template for `.env`. |

---

## SSL (Certbot)

Run **on the server** once per domain:

```bash
certbot certonly --nginx -d n8n.example.com -d www.n8n.example.com
```

Replace `n8n.example.com` with your actual domain.

---

## Nginx configuration

Use the example config in `nginx-config/n8n.example.com` to put n8n behind Nginx with HTTPS, WebSockets, and security headers.

### 1. Get SSL certificates first

```bash
certbot certonly --nginx -d n8n.example.com -d www.n8n.example.com
```

### 2. Copy and customize the config

On the server:

```bash
sudo cp /path/to/nginx-config/n8n.example.com /etc/nginx/sites-available/n8n.example.com
sudo nano /etc/nginx/sites-available/n8n.example.com
```

Replace every `n8n.example.com` with your real domain (server_name and SSL paths). Certbot stores certs under `/etc/letsencrypt/live/<domain>/`.

### 3. Enable the site and reload Nginx

```bash
sudo ln -s /etc/nginx/sites-available/n8n.example.com /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

### What the config does

| Part | Purpose |
|------|--------|
| Port 80 block | Redirects HTTP → HTTPS (301). |
| Port 443 block | SSL (Let’s Encrypt), HTTP/2, security headers (X-Frame-Options, HSTS, etc.). |
| `client_max_body_size 50M` | Allows larger workflow uploads. |
| `location /` | Proxies to n8n on `http://127.0.0.1:5678`. |
| WebSocket headers | `Upgrade` and `Connection "upgrade"` for n8n’s real-time UI. |
| Proxy headers | Host, X-Real-IP, X-Forwarded-*, Authorization for auth and correct URLs. |
| `limit_except` | Restricts to GET, POST, PUT, PATCH, DELETE, OPTIONS, HEAD. |
| Timeouts (120s) | Enough for long-running requests. |
| `proxy_buffering off` | Better for streaming/WebSockets. |
| Logs | `n8n_error.log` and `n8n_access.log` under `/var/log/nginx/`. |

Ensure n8n is bound to `127.0.0.1:5678` (or the port you use in `proxy_pass`). With Docker, the compose file usually maps host `5678` to the n8n container.

---

## Manual commands (on the server)

When you’re SSH’d in and need to run compose by hand (use `REMOTE_DIR` from `deploy.config`, e.g. `/home/n8n`):

```bash
cd $REMOTE_DIR   # e.g. cd /home/n8n
docker compose down
docker compose build n8n
docker compose up -d
docker compose logs -f
```

---

## Docker basics

| Command | Description |
|--------|-------------|
| `docker ps` | List running containers |
| `docker images` / `docker image ls` | List images |
| `docker volume ls` | List volumes |
| `docker network ls` | List networks |
| `docker rmi <IMAGE_ID>` | Remove image by ID |
| `docker volume rm <VOLUME_NAME>` | Remove volume by name |
| `docker network rm <NETWORK_NAME>` | Remove network by name |

---

## n8n Compose (on server)

From the project directory on the server (same as `REMOTE_DIR` in `deploy.config`, e.g. `/home/n8n`):

```bash
cd $REMOTE_DIR   # or e.g. cd /home/n8n
```

| Command | Description |
|--------|-------------|
| `docker compose down` | Stop and remove containers |
| `docker compose up -d` | Start n8n and Postgres in background |
| `docker compose logs -f` | Follow logs (n8n + Postgres) |
| `docker compose logs -f n8n` | Follow n8n logs only |
| `docker compose logs -f postgres` | Follow Postgres logs only |
| `docker compose down -v` | Stop and remove containers, networks, volumes, and images from `up` |

---

## Volumes

Default Compose volumes:

| Volume | Purpose |
|--------|--------|
| `n8n_n8n_data` | n8n app data |
| `n8n_postgres_data` | Postgres data |

### Inspect volume on host

```bash
ls /var/lib/docker/volumes/n8n_n8n_data/_data
```

### Shell inside volume (read/write)

```bash
docker run --rm -it -v n8n_n8n_data:/data ubuntu bash
cd /data
ls -la
# ... do what you need ...
exit
```

### Backup n8n data to current directory

```bash
docker run --rm -v n8n_n8n_data:/data -v $(pwd):/backup ubuntu bash -c "cp -r /data/* /backup/"
```

Run this from a directory where you want the backup (e.g. `~/backups/n8n-$(date +%Y%m%d)`).

---

## Postgres

### Connect to Postgres (psql)

```bash
docker exec -it n8n-postgres-1 psql -U n8nuser -d n8n
```

### Useful psql commands

| Command | Description |
|--------|-------------|
| `\dt` | List tables |
| `\du` | List users |
| `\l` | List databases |
| `\q` | Quit |

---

## n8n container

### Shell into n8n container

```bash
docker exec -it n8n-n8n-1 sh
```

### Inside container

```bash
npm list -g --depth=0
node -v
```

---

## Quick reference

**From local (using scripts):**

- **Deploy:** `./deploy.sh`
- **Health check:** `./health-check.sh`
- **Logs:** `./view-logs.sh`

**On server (in `REMOTE_DIR`):**

- **Start:** `docker compose up -d`
- **Stop:** `docker compose down`
- **Rebuild & start:** `docker compose down && docker compose build n8n && docker compose up -d`
- **Logs:** `docker compose logs -f`
- **Backup data:** run the backup `docker run ...` from a chosen directory (see Volumes → Backup above)

---

**Danish Ashraf** · [danish.ashraf@codehills.net](mailto:danish.ashraf@codehills.net) · [https://codehills.net](https://codehills.net)
