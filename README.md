# MkDevServer

PaperMC 26.3 development server running all Cuboids plugins (MkBridge, MkWarps, MkExp, MkMaint, dChat, and MkDevUtils for the dev server) from the git submodules in `plugins/`.

Requires JDK 25 (`java` on `PATH`), `make`, `curl`, and `jq`.

```sh
git clone --recurse-submodules https://github.com/4fun-cuboids/mkdevserver
make watch   # build everything, start the server, rebuild and restart on plugin source changes
make server  # build what changed and (re)start the server once
make update  # pull mkdevserver and the latest plugin commits, then rebuild and restart
make dist    # build dist/plugins.tar.gz: versionless plugin jars to extract into the production plugins dir
make deploy  # make dist, then upload it to production with Ansible
make stop
make docker  # build the Docker image from the current checkout and (re)start it with Compose
make docker-build  # only build the Docker image, without (re)starting it (also plain `make`)
```

The server runs in the background in `dev-server/` (offline mode, everyone joining gets op and Creative), logging to `dev-server/server.log`.

Add `RELEASE=1` (like `make docker RELEASE=1`) to leave out MkDevUtils. To switch a running local dev server to release, `make stop` first.

`make docker` runs the server in a container instead (needs only Docker): the image build runs the Makefile, one stage per plugin, so rebuilding the image picks up the checked-out plugin versions and rebuilds only the plugins that changed (`git submodule update --remote` first for the latest ones). The server data lives in `docker-server/` and survives rebuilds; the jars and `server.properties` come from the image on every start. `/restart` stops the server and Compose starts it again. Logs: `docker compose logs -f`; console: `docker compose attach server` (detach with Ctrl+P Ctrl+Q); stop: `docker compose down`.

A new plugin also needs its own stage in the `Dockerfile`. Paper is downloaded again only when the `Makefile` changes (or with `docker compose build --no-cache`).

`make deploy` needs Ansible and an `inventory.ini` (copy `inventory.example.ini`). It removes versioned jars of the uploaded plugins (like `MkBridge-1.1.0.jar`) from `plugins_dir`, then unpacks the archive there. The new jars load on the next restart.
