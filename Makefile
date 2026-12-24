# Local development. `make help` lists the targets.
# Port 5001: macOS AirPlay Receiver listens on 5000, and so does the redux project.
PORT ?= 5001
BIN  := $(CURDIR)/.venv/bin
export PATH := $(BIN):$(PATH)

.PHONY: help setup seed search reindex run worker mail test shell

help:
	@echo "make setup    virtualenv, packages, SQLite database, translations"
	@echo "make seed     sample users, posts and messages (password in dev_seed.py)"
	@echo "make run      http://127.0.0.1:$(PORT)"
	@echo "make search   Elasticsearch on port 9200 (set ELASTICSEARCH_URL in .env first)"
	@echo "make reindex  add existing posts to the search index"
	@echo "make worker   background jobs (needs Redis: brew services start redis)"
	@echo "make mail     debug mail server on port 8025 that prints messages"
	@echo "make test     unit tests"
	@echo "make shell    flask shell"

# Python 3.11: some pinned packages have no wheels for 3.12 and later.
setup:
	[ -d .venv ] || uv venv --python 3.11 .venv
	uv pip install --python .venv/bin/python -r requirements.txt
	[ -f .env ] || cp env.example .env
	$(BIN)/flask db upgrade
	$(BIN)/flask translate compile

seed:
	$(BIN)/python dev_seed.py

run:
	$(BIN)/flask run --host 127.0.0.1 --port $(PORT)

# OBJC_DISABLE_INITIALIZE_FORK_SAFETY: rq forks per job, which macOS otherwise aborts.
worker:
	OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES $(BIN)/rq worker microblog-tasks

ES_VERSION := 8.19.9
ES := .dev/elasticsearch-$(ES_VERSION)
ES_FILE := elasticsearch-$(ES_VERSION)-darwin-aarch64.tar.gz

# Elastic's own build (500 MB, Apple Silicon): it is not in Homebrew. No password, this Mac only.
$(ES):
	mkdir -p .dev
	cd .dev && curl -fO https://artifacts.elastic.co/downloads/elasticsearch/$(ES_FILE)
	cd .dev && curl -fsS https://artifacts.elastic.co/downloads/elasticsearch/$(ES_FILE).sha512 | shasum -a 512 -c
	cd .dev && tar xzf $(ES_FILE) && rm $(ES_FILE)

search: | $(ES)
	ES_JAVA_OPTS="-Xms512m -Xmx512m" $(ES)/bin/elasticsearch -E discovery.type=single-node \
	  -E http.host=127.0.0.1 -E transport.host=127.0.0.1 -E http.port=9200 \
	  -E xpack.security.enabled=false -E xpack.ml.enabled=false -E ingest.geoip.downloader.enabled=false

reindex:
	$(BIN)/python -c "from microblog import app; from app.models import Post; app.app_context().push(); Post.reindex()"

mail:
	$(BIN)/aiosmtpd -n -c aiosmtpd.handlers.Debugging stdout -l 127.0.0.1:8025

test:
	$(BIN)/python tests.py

shell:
	$(BIN)/flask shell
