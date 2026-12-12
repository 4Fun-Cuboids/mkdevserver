PLUGINS := mkbridge mkwarps mkexp mkmaint dchat2
# Only for the dev server (op and Creative for everyone joining): RELEASE=1 and `make dist` leave it out.
DEV_PLUGINS := mkdevutils
SERVER_DIR := dev-server
PLUGINS_DIR := $(SERVER_DIR)/plugins
PAPER_JAR := $(SERVER_DIR)/paper.jar
SERVER_JARS := $(PLUGINS:%=$(PLUGINS_DIR)/%.jar) $(if $(RELEASE),,$(DEV_PLUGINS:%=$(PLUGINS_DIR)/%.jar))
SERVER_PID := $(SERVER_DIR)/server.pid
WATCH_STAMP := $(SERVER_DIR)/.watch
DIST_DIR := dist
# Tags the Docker image; -dirty marks uncommitted changes, plugin submodules included.
VERSION := $(shell git describe --always --dirty)
SOURCES := $(wildcard plugins/*/src plugins/*/*.gradle.kts plugins/*/gradle.properties)

.PHONY: server build docker docker-build FORCE watch update dist deploy stop clean nuke
.SECONDEXPANSION:

# Only rebuilds the image; the running server keeps going until the next `make docker`.
docker-build:
	TARGET=$(if $(RELEASE),release,dev) VERSION=$(VERSION) docker compose build

server: $(SERVER_PID)

# Everything the server needs, without starting it.
build: $(SERVER_JARS) $(PAPER_JAR)

# Rebuilds the image from the current checkout and recreates the container; the world stays in docker-server/.
docker:
	TARGET=$(if $(RELEASE),release,dev) VERSION=$(VERSION) docker compose up -d --build

# Moves every plugin to the latest commit of its branch; the sub-make sees the new sources.
update:
	git pull
	git submodule update --init --remote
	@$(MAKE) --no-print-directory server

# Plugin jars without versions (and without MkDevUtils), so extracting the archive into the production
# plugins directory overwrites the previous upload.
dist: $(PLUGINS:%=$(PLUGINS_DIR)/%.jar)
	mkdir -p $(DIST_DIR)/plugins
	@names=; for plugin in $(PLUGINS); do \
		jar=$$(ls -t plugins/$$plugin/build/libs/*-*.jar | head -n 1); \
		name=$$(basename "$${jar%-*}").jar; \
		cp "$$jar" $(DIST_DIR)/plugins/$$name; \
		names="$$names $$name"; \
	done; \
	cd $(DIST_DIR)/plugins && tar -czf ../plugins.tar.gz $$names && echo "$(DIST_DIR)/plugins.tar.gz:$$names"

deploy: dist
	ansible-playbook -i inventory.ini deploy.yml

# Make decides what to rebuild; the loop only notices that something changed since the last attempt,
# so a failed build waits for the next edit instead of retrying every second.
watch: | $(SERVER_DIR)
	@touch $(WATCH_STAMP)
	-@$(MAKE) --no-print-directory server
	@echo "Watching $(PLUGINS) (log: $(SERVER_DIR)/server.log)"
	@while sleep 1; do \
		if [ -n "$$(find $(SOURCES) -type f -newer $(WATCH_STAMP) | head -n 1)" ]; then \
			touch $(WATCH_STAMP); \
			$(MAKE) --no-print-directory server || true; \
		fi; \
	done

$(SERVER_DIR) $(PLUGINS_DIR):
	mkdir -p $@

$(SERVER_DIR)/eula.txt: | $(SERVER_DIR)
	echo "eula=true" > $@

$(PAPER_JAR): | $(SERVER_DIR)
	curl -fL -o $@ "$$(curl -fsSL https://fill.papermc.io/v3/projects/paper/versions/26.3/builds/latest | jq -r '.downloads."server:default".url')"

# Each plugin's own Makefile knows its sources and copies its jar to SERVER_PLUGIN only when it was rebuilt,
# so asking it every time restarts the server only after real changes.
$(PLUGINS_DIR)/%.jar: FORCE | $(PLUGINS_DIR)
	@$(MAKE) --no-print-directory -C plugins/$* SERVER_PLUGIN=$(abspath $@) $(abspath $@)

$(SERVER_DIR)/start.sh: start.sh | $(SERVER_DIR)
	cp $< $@

$(SERVER_PID): $(SERVER_JARS) $(SERVER_DIR)/start.sh | $(SERVER_DIR)/eula.txt $(PAPER_JAR)
	@$(MAKE) --no-print-directory stop
	$(if $(RELEASE),rm -f $(PLUGINS_DIR)/mkdevutils.jar)
	printf "online-mode=false\nwhite-list=false\nenforce-whitelist=false\nop-permission-level=4\n" > $(SERVER_DIR)/server.properties
	cd $(SERVER_DIR) && { ./start.sh & echo $$! > server.pid; }

# Stops the server, whether it runs locally or in Docker.
stop:
	@docker compose down 2>/dev/null || true
	@if [ -f $(SERVER_PID) ]; then \
		pid=$$(cat $(SERVER_PID)); \
		kill $$pid 2>/dev/null || true; \
		while kill -0 $$pid 2>/dev/null; do sleep 0.5; done; \
		rm -f $(SERVER_PID); \
	fi

clean: stop
	for plugin in $(PLUGINS); do (cd plugins/$$plugin && ./gradlew clean); done
	rm -f $(SERVER_JARS)

# Stops everything and deletes every untracked file here and in the plugins, server data and worlds included.
# Only inventory.ini survives.
nuke: stop
	docker compose down --rmi local 2>/dev/null || true
	git clean -dffx -e inventory.ini
	git submodule foreach --quiet git clean -dffx
