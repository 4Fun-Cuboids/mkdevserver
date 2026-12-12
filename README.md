# MkDevServer

PaperMC 26.3 development server running all Cuboids plugins (MkBridge, MkWarps, MkExp, MkMaint, dChat, and MkDevUtils for the dev server) from the git submodules in `plugins/`.

Requires JDK 25 (`java` on `PATH`), [Task](https://taskfile.dev), `make`, `curl`, and `jq`. On macOS, `task deps-macos` installs the rest with Homebrew.

```sh
git clone --recurse-submodules https://github.com/4fun-cuboids/mkdevserver
task watch   # build everything, start the server, rebuild and restart on plugin source changes
task server  # build what changed and (re)start the server once
task update  # pull mkdevserver and the latest plugin commits, then rebuild and restart
task dist    # build dist/plugins.tar.gz: versionless plugin jars to extract into the production plugins dir
task deploy  # task dist, then deploy it with Ansible into persistent/plugins/ (INVENTORY=production for the server)
task stop
task docker  # build the Docker image from the current checkout and (re)start it with Compose
task docker-build  # only build the Docker image, without (re)starting it (also plain `task`)
task docker-restart  # restart the Docker server without rebuilding, e.g. after task deploy
```

The server runs in the background in `dev-server/` (offline mode, everyone joining gets op and Creative), logging to `dev-server/server.log`.

Add `RELEASE=1` (like `task docker RELEASE=1`) to leave out MkDevUtils. To switch a running local dev server to release, `task stop` first.

`task docker` runs the server in a container instead (needs only Docker): the image build runs the Taskfile, one stage per plugin, so rebuilding the image picks up the checked-out plugin versions and rebuilds only the plugins that changed (`git submodule update --remote` first for the latest ones). The world and each plugin's folder (configs and data) live on the host, in `persistent/world/` and `persistent/plugins/`, and survive rebuilds; everything else, plugin jars included, starts fresh with each new container. `/restart` stops the server and Compose starts it again. Logs: `docker compose logs -f`; console: `docker compose attach server` (detach with Ctrl+P Ctrl+Q); stop: `docker compose down`.

A new plugin also needs its own stage in the `Dockerfile`. Paper is downloaded again only when the `Taskfile.yml` changes (or with `docker compose build --no-cache`).

`task deploy` needs Ansible. It deploys into `persistent/plugins/` for the Docker server, or with `INVENTORY=production` to the hosts in `inventories/production/hosts.ini`. It removes versioned jars of the uploaded plugins (like `MkBridge-1.1.0.jar`) from `plugins_dir`, then unpacks the archive there. The new jars load on the next restart. It also uploads `configs/<Plugin>/` into `plugins_dir/<Plugin>/`, filling `.j2` templates from the `secrets.yml` next to the inventory's `hosts.ini`, encrypted with Ansible Vault with the password from `VAULT_PASSWORD` in `.env` (not tracked). Create one per inventory, each with its own `discord_token: ...`:

```sh
ansible-vault create inventories/local/secrets.yml   # asks for the password: the one in .env
```
