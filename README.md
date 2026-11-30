# Infisical + Traefik on Podman

Infisical only (backend + Postgres + Redis) behind Traefik, with TLS either
**self-signed (generated for you)** or **Let's Encrypt**. Runs rootless with `podman-compose`.

```
Browser --HTTPS--> Traefik --http--> Infisical (8080) --> Postgres / Redis
```

## Requirements
- `podman` and `podman-compose` (>= 1.0.6), `openssl`, `make`

## Quick start (self-signed)
```bash
make init                # creates .env with random secrets
nano .env                # set DOMAIN, SITE_URL (TLS_MODE=selfsigned)
make allow-low-ports     # only if using ports 80/443 rootless (or set 8080/8443 in .env)
make up
make trust-info          # how to trust certs/ca.crt, add hosts entry
```
Open `SITE_URL`, create the admin account.

If you use `HTTPS_PORT=8443`, set `SITE_URL=https://infisical.local:8443`.

## Let's Encrypt
In `.env`:
```
TLS_MODE=letsencrypt
DOMAIN=infisical.example.com      # public DNS must point to this host
SITE_URL=https://infisical.example.com
ACME_EMAIL=you@example.com
HTTP_PORT=80
HTTPS_PORT=443
```
Port 80 must be reachable from the internet (HTTP-01 challenge). Test first with the
staging `ACME_CASERVER` (see `.env.example`), then switch back to production and
`rm letsencrypt/acme.json; make restart`.

## Commands
| Command | What it does |
|---|---|
| `make init` | create `.env` + secrets |
| `make up` / `make down` | start / stop (runs migration first) |
| `make certs FORCE=1` | regenerate self-signed certs |
| `make logs` / `make ps` | logs / status |
| `make clean` | remove containers and volumes (**deletes data**) |

## Notes
- Back up `ENCRYPTION_KEY` and `AUTH_SECRET` from `.env`: losing them makes stored secrets unrecoverable.
- Traefik uses the **file provider** (no Podman socket needed). Config is rendered into
  `traefik/dynamic/infisical.yml` by `make render`.
- Pin `INFISICAL_VERSION` in `.env` for reproducible upgrades; after changing it run `make up` (re-runs migration).
- On SELinux hosts the volumes use `:Z` already.
