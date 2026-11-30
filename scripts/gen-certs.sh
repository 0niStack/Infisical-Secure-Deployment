#!/usr/bin/env bash
# Generate a local CA + a server certificate for DOMAIN (+ SAN_IPS).
# Import certs/ca.crt into your browser/OS to trust it.
set -euo pipefail
cd "$(dirname "$0")/.."
set -a; . ./.env; set +a
OUT=certs
mkdir -p "$OUT"

if [ -f "$OUT/server.crt" ] && [ "${FORCE:-0}" != "1" ]; then
  echo "certs/server.crt exists (use FORCE=1 to regenerate)"; exit 0
fi

# Build SAN list
SAN="DNS:${DOMAIN}"
IFS=',' read -ra EXTRA <<< "${SAN_IPS:-}"
for e in "${EXTRA[@]}"; do
  e="$(echo "$e" | xargs)"; [ -z "$e" ] && continue
  if [[ "$e" =~ ^[0-9.]+$ || "$e" == *:* ]]; then SAN="$SAN,IP:$e"; else SAN="$SAN,DNS:$e"; fi
done
if [[ "$DOMAIN" =~ ^[0-9.]+$ ]]; then SAN="${SAN/DNS:$DOMAIN/IP:$DOMAIN}"; fi
echo "SAN: $SAN"

# CA (10 years)
if [ ! -f "$OUT/ca.key" ] || [ "${FORCE:-0}" = "1" ]; then
  openssl genrsa -out "$OUT/ca.key" 4096
  openssl req -x509 -new -nodes -key "$OUT/ca.key" -sha256 -days 3650 \
    -subj "/O=Infisical Local/CN=Infisical Local CA" -out "$OUT/ca.crt"
fi

# Server key + CSR + cert (825 days)
openssl genrsa -out "$OUT/server.key" 2048
openssl req -new -key "$OUT/server.key" -subj "/O=Infisical Local/CN=${DOMAIN}" -out "$OUT/server.csr"
cat > "$OUT/server.ext" <<EXT
authorityKeyIdentifier=keyid,issuer
basicConstraints=CA:FALSE
keyUsage=digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=${SAN}
EXT
openssl x509 -req -in "$OUT/server.csr" -CA "$OUT/ca.crt" -CAkey "$OUT/ca.key" \
  -CAcreateserial -out "$OUT/server.crt" -days 825 -sha256 -extfile "$OUT/server.ext"
# Include the CA in the served chain
cat "$OUT/ca.crt" >> "$OUT/server.crt"
rm -f "$OUT/server.csr" "$OUT/server.ext" "$OUT/ca.srl"
chmod 644 "$OUT/server.crt" "$OUT/ca.crt"; chmod 644 "$OUT/server.key"
echo "Done. Trust this CA on your clients: $OUT/ca.crt"
