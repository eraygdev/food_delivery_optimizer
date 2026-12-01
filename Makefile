# ===RETA*===
# DO NOT EDIT THIS BLOCK — managed by reta (update with: reta init --update).
#
# Rules & usage:
#   - Do NOT define `help:` — `base.mk` generates a combined `help` for all targets.
#   - Override any base target (e.g. `clean`, `up`, `check`, `test`) below `# ===========`.
#   - Section heading: `# === Section Name ===` (shown as a bold yellow header).
#   - Documented target: `name:  ## Short description` (targets without `##` run
#     normally, but stay hidden from `make help`).
#   - Next-step hints: place `# Next 1: <cmd>  <desc>` (or `# Next: ...`) directly
#     above a target and end its recipe with `@$(NEXT)`. Respects
#     `RETA_HINTS=off` and `reta config hints off`.

RETA_BASE := $(HOME)/.reta/lib/base.mk
ifeq ($(wildcard $(RETA_BASE)),)
$(info ❌ [reta] reta toolkit is not installed.)
$(info Install: git clone https://github.com/eraygdev/reta-toolkit.git ~/.reta && ~/.reta/install.sh)
$(error $(RETA_BASE) missing)
endif
include $(RETA_BASE)

# Inherited base targets (from ~/.reta/lib/base.mk):
#   help           Show all targets (base + project)                     -> make help (default)
#   help-base      Show only base targets                                -> make help-base
#   help-project   Show only project-specific targets                    -> make help-project
#   up             Start the stack                                       -> docker compose up -d
#   down           Stop the stack                                        -> docker compose down
#   restart        Restart services                                      -> docker compose restart
#   rebuild        Rebuild and restart (force-recreate)                  -> docker compose up -d --build --force-recreate
#   ps             Show service status                                   -> docker compose ps
#   sh             Open shell in a container (make sh SERVICE=api)       -> docker compose exec $(SERVICE) sh
#   logs           Stream logs (this terminal)                           -> docker compose logs -f --tail 50
#   logs-all       Stream logs from all services (no prefix)             -> docker compose logs --no-log-prefix -f --tail 50
#   logs-t         Stream logs in a new terminal tab                     -> open terminal tab running docker compose logs -f --tail 50
#   logs-errors    Stream only errors (live filter)                      -> docker compose logs -f --tail 0 | grep -iE "error|fatal|exception|traceback"
#   logs-warn      Stream only warnings (live filter)                    -> docker compose logs -f --tail 0 | grep -iE "warn"
#   clean          Remove Python caches                                  -> delete __pycache__, *.pyc, .pytest_cache, coverage
#   clean-docker   Safe docker prune (volumes preserved)                 -> docker builder prune -f && docker image prune -f && docker container prune -f
#   export         Export source for AI context (DIR=$(DIR))             -> reta export --dir $(DIR)
#   clean-export   Remove old export and regenerate (DIR=$(DIR))         -> reta export --dir $(DIR) --clean
#   clean-exports  Delete all files inside exports/ (with confirmation)  -> reta export --dir $(DIR) --clean-exports
#   git-sync       Fetch, rebase, delete gone branches                   -> git fetch --prune && git pull --rebase (deletes gone branches)
#   git-status     Short git status                                      -> git status -sb
#   check-secrets  Scan repo for tracked .env files and leaked secrets   -> reta check-secrets
#   check          Run linters (ruff, mypy) and test suite               -> check.sh (ruff, mypy, $(TEST_CMD))
#   test           Run test suite (uses TEST_CMD)                        -> check.sh --test-only ($(TEST_CMD))
# ===========

# ===========================================================================
# Project Targets
#
# Quality & Test Runner (~/.reta/lib/check.sh):
#   - `make check` runs ruff, mypy, and `$(TEST_CMD)`. `make test` runs only
#     `$(TEST_CMD)` (both targets are provided by base.mk).
#   - Host vs Docker: checks `.venv/bin`, `venv/bin`, and host `PATH` first. If
#     a tool is missing on host and a Compose file exists, it inspects running
#     containers (`docker exec`). If Docker or containers are stopped, it prints
#     a clear warning instead of a misleading install hint.
#   - `SERVICE`: optional (`SERVICE ?= app` or `make check SERVICE=app`). Leave
#     unset to auto-detect across all running Compose containers.
#   - `TEST_CMD`: defaults to `bash tests/run.sh` if `tests/run.sh` exists,
#     otherwise `pytest`. Multi-word commands/flags work (e.g.
#     `TEST_CMD ?= python -m pytest -q`).
#
# Test formatting & assertion library (~/.reta/lib/test.sh):
#   - Source `~/.reta/lib/test.sh` inside your Bash test scripts (e.g.
#     `tests/run.sh`) for colored PASS/FAIL output, assertions (`assert_eq`,
#     `assert_contains`, `assert_exit_code`), `run_test`, and `report`.
#   - Example `tests/run.sh`:
#       source "$HOME/.reta/lib/test.sh"
#       test_unit() { pytest -q; }   # works with any CLI, Go, or Python command
#       run_test "unit suite" test_unit
#       report
# ===========================================================================

TEST_CMD ?= $(if $(wildcard tests/run.sh),bash tests/run.sh,pytest)

IMAGE_NAME := food-delivery-router

hi:  ## Say hello
	@echo "Hi👋"

# === Routing Engine ===

build:  ## Build the Docker image
	$(call SHOW_CMD,docker build -t $(IMAGE_NAME) .)
	@docker build -t $(IMAGE_NAME) .

run:  ## Run the multi-order routing prototype
	$(call SHOW_CMD,docker run --rm $(IMAGE_NAME))
	@docker run --rm $(IMAGE_NAME)

run-interactive:  ## Run interactive CLI to enter custom orders and routes
	$(call SHOW_CMD,docker run --rm -it $(IMAGE_NAME) python -m src.main --interactive)
	@docker run --rm -it $(IMAGE_NAME) python -m src.main --interactive

web:  ## Start interactive web presentation on http://localhost:8000
	$(call SHOW_CMD,docker run --rm -p 8000:8000 $(IMAGE_NAME) python -m src.web.server)
	@docker run --rm -p 8000:8000 $(IMAGE_NAME) python -m src.web.server

present: web

test:  ## Run all unit tests with pytest
	$(call SHOW_CMD,docker run --rm $(IMAGE_NAME) pytest -v)
	@docker run --rm $(IMAGE_NAME) pytest -v

benchmark:  ## Run logarithmic efficiency benchmarks
	$(call SHOW_CMD,docker run --rm $(IMAGE_NAME) python -m src.benchmark.analyzer)
	@docker run --rm $(IMAGE_NAME) python -m src.benchmark.analyzer

visualize:  ## Generate route map and complexity PNG charts into outputs/
	@mkdir -p outputs
	$(call SHOW_CMD,docker run --rm --user $$(id -u):$$(id -g) -e MPLCONFIGDIR=/tmp/matplotlib -v "$(CURDIR)/outputs:/app/outputs" $(IMAGE_NAME) python -m src.visualization.plotter)
	@docker run --rm --user $$(id -u):$$(id -g) -e MPLCONFIGDIR=/tmp/matplotlib -v "$(CURDIR)/outputs:/app/outputs" $(IMAGE_NAME) python -m src.visualization.plotter

create-map:  ## Generate a random 10x10 city map (outputs/0001_map.png, 0002_map.png, ...)
	@mkdir -p outputs
	$(call SHOW_CMD,docker run --rm --user $$(id -u):$$(id -g) -e MPLCONFIGDIR=/tmp/matplotlib -v "$(CURDIR)/outputs:/app/outputs" $(IMAGE_NAME) python -m src.visualization.map_generator)
	@docker run --rm --user $$(id -u):$$(id -g) -e MPLCONFIGDIR=/tmp/matplotlib -v "$(CURDIR)/outputs:/app/outputs" $(IMAGE_NAME) python -m src.visualization.map_generator

create_map: create-map

clear-maps:  ## Delete all generated NNNN_map.png files after confirmation
	@shopt -s nullglob; \
	maps=(outputs/[0-9][0-9][0-9][0-9]_map.png); \
	if [ $${#maps[@]} -eq 0 ]; then \
		echo "No generated maps found in outputs/."; \
		exit 0; \
	fi; \
	echo "Maps to delete ($${#maps[@]} files):"; \
	printf "  - %s\n" "$${maps[@]}"; \
	read -r -p "Delete all generated maps? [y/N]: " ans; \
	if [[ "$$ans" =~ ^[yY]$$ ]]; then \
		rm -f "$${maps[@]}"; \
		echo "All generated maps deleted."; \
	else \
		echo "Operation cancelled."; \
	fi

.PHONY: hi build run run-interactive web present test benchmark visualize create-map create_map clear-maps