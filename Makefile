# Every directory in plugins/ (the git submodules) is a plugin.
PLUGINS := $(notdir $(wildcard plugins/*))
SERVER_DIR := dev-server
PLUGINS_DIR := $(SERVER_DIR)/plugins
PAPER_JAR := $(SERVER_DIR)/paper.jar
# DevAutoOp (op and Creative for everyone joining) is built from MkBridge's sources; RELEASE=1 leaves it out.
DEV_JARS := $(if $(RELEASE),,$(if $(filter mkbridge,$(PLUGINS)),$(PLUGINS_DIR)/DevAutoOp.jar))
SERVER_JARS := $(PLUGINS:%=$(PLUGINS_DIR)/%.jar) $(DEV_JARS)
SERVER_PID := $(SERVER_DIR)/server.pid
WATCH_STAMP := $(SERVER_DIR)/.watch
DIST_DIR := dist
SOURCES := $(PLUGINS:%=plugins/%/src) $(wildcard $(PLUGINS:%=plugins/%/*.gradle.kts) $(PLUGINS:%=plugins/%/gradle.properties))

.PHONY: server build jars docker watch update dist deploy stop clean
.SECONDEXPANSION:

server: $(SERVER_PID)

# Everything the server needs, without starting it.
build: $(SERVER_JARS) $(PAPER_JAR)

jars: $(SERVER_JARS)

# Rebuilds the image from the current checkout and recreates the container; the world stays in docker-server/.
docker:
	RELEASE=$(RELEASE) docker compose up -d --build

# Moves every plugin to the latest commit of its branch; the sub-make sees the new sources.
update:
	git pull
	git submodule update --init --remote
	@$(MAKE) --no-print-directory server

# Plugin jars without versions (and without DevAutoOp), so extracting the archive into the production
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

# The plugin jar is the newest versioned jar (DevAutoOp.jar has no version) Gradle left in build/libs.
$(PLUGINS_DIR)/%.jar: $$(shell find plugins/$$*/src -type f) $$(wildcard plugins/$$*/*.gradle.kts plugins/$$*/gradle.properties) | $(PLUGINS_DIR)
	cd plugins/$* && ./gradlew build
	cp "$$(ls -t plugins/$*/build/libs/*-*.jar | head -n 1)" $@

$(PLUGINS_DIR)/DevAutoOp.jar: $$(shell find plugins/mkbridge/src/dev -type f) | $(PLUGINS_DIR)
	cd plugins/mkbridge && ./gradlew devJar
	cp plugins/mkbridge/build/libs/DevAutoOp.jar $@

$(SERVER_DIR)/start.sh: start.sh | $(SERVER_DIR)
	cp $< $@

$(SERVER_PID): $(SERVER_JARS) $(SERVER_DIR)/start.sh | $(SERVER_DIR)/eula.txt $(PAPER_JAR)
	@$(MAKE) --no-print-directory stop
	$(if $(RELEASE),rm -f $(PLUGINS_DIR)/DevAutoOp.jar)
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
