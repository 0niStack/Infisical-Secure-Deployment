SHELL := /bin/bash
ifneq (,$(wildcard .env))
include .env
export
endif

COMPOSE := podman-compose -f compose.yaml $(if $(filter letsencrypt,$(TLS_MODE)),-f compose.letsencrypt.yaml)

.PHONY: init certs render up down restart logs ps migrate trust-info allow-low-ports clean

init:            ## create .env with generated secrets
	@bash scripts/init-env.sh

certs:           ## (re)generate self-signed CA + server cert (FORCE=1 to overwrite)
	@bash scripts/gen-certs.sh

render:
	@bash scripts/render.sh

migrate:
	$(COMPOSE) up -d db redis
	@echo "waiting for postgres..."; sleep 8
	$(COMPOSE) --profile migrate run --rm db-migration

up: render       ## start everything
	@if [ "$(TLS_MODE)" = "selfsigned" ]; then bash scripts/gen-certs.sh; fi
	@if [ "$(TLS_MODE)" = "letsencrypt" ]; then mkdir -p letsencrypt && touch letsencrypt/acme.json && chmod 600 letsencrypt/acme.json; fi
	$(MAKE) migrate
	$(COMPOSE) up -d
	@echo; echo "Open: $(SITE_URL)"

down:
	$(COMPOSE) down

restart: down up

logs:
	$(COMPOSE) logs -f --tail=100

ps:
	$(COMPOSE) ps

allow-low-ports: ## let rootless Podman bind 80/443
	echo 'net.ipv4.ip_unprivileged_port_start=80' | sudo tee /etc/sysctl.d/99-podman-ports.conf
	sudo sysctl --system >/dev/null

trust-info:
	@echo "Import certs/ca.crt into your OS/browser trust store."
	@echo "Linux: sudo cp certs/ca.crt /usr/local/share/ca-certificates/infisical-ca.crt && sudo update-ca-certificates"
	@echo "Hosts entry (if DOMAIN is local): echo '<server-ip> $(DOMAIN)' | sudo tee -a /etc/hosts"

clean:           ## remove containers AND data volumes
	$(COMPOSE) down -v
