#!/usr/bin/env bash
# Render Traefik dynamic config for the chosen TLS mode
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; . ./.env; set +a
mkdir -p traefik/dynamic        # <-- add this line
F=traefik/dynamic/infisical.yml

cat > "$F" <<YML
http:
  middlewares:
    secure-headers:
      headers:
        stsSeconds: 31536000
        stsIncludeSubdomains: true
        contentTypeNosniff: true
        frameDeny: true
  routers:
    infisical:
      rule: "Host(\`${DOMAIN}\`)"
      entryPoints: [websecure]
      service: infisical
      middlewares: [secure-headers]
YML

if [ "${TLS_MODE}" = "letsencrypt" ]; then
cat >> "$F" <<YML
      tls:
        certResolver: le
        domains:
          - main: "${DOMAIN}"
YML
else
cat >> "$F" <<YML
      tls: {}
YML
fi

cat >> "$F" <<YML
  services:
    infisical:
      loadBalancer:
        servers:
          - url: "http://infisical:8080"
YML

if [ "${TLS_MODE}" != "letsencrypt" ]; then
cat >> "$F" <<YML
tls:
  certificates:
    - certFile: /certs/server.crt
      keyFile: /certs/server.key
YML
fi
echo "rendered $F (TLS_MODE=${TLS_MODE})"
