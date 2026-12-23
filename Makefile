# Local development. `make help` lists the targets.
# Port 5001: macOS AirPlay Receiver listens on 5000, and so does the redux project.
PORT ?= 5001
BIN  := $(CURDIR)/.venv/bin
export PATH := $(BIN):$(PATH)

.PHONY: help setup run worker mail test shell

help:
	@echo "make setup    virtualenv, packages, SQLite database, translations"
	@echo "make run      http://127.0.0.1:$(PORT)"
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

run:
	$(BIN)/flask run --host 127.0.0.1 --port $(PORT)

# OBJC_DISABLE_INITIALIZE_FORK_SAFETY: rq forks per job, which macOS otherwise aborts.
worker:
	OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES $(BIN)/rq worker microblog-tasks

mail:
	$(BIN)/aiosmtpd -n -c aiosmtpd.handlers.Debugging stdout -l 127.0.0.1:8025

test:
	$(BIN)/python tests.py

shell:
	$(BIN)/flask shell
