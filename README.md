# MkDevServer

PaperMC 26.3 development server running all Cuboids plugins (MkBridge, MkWarps, MkExp, MkMaint, dChat) from git submodules.

Requires JDK 25 (`java` on `PATH`), `make`, `curl`, and `jq`.

```sh
git clone --recurse-submodules https://github.com/4fun-cuboids/mkdevserver
make watch   # build everything, start the server, rebuild and restart on plugin source changes
make server  # build what changed and (re)start the server once
make update  # pull mkdevserver and the latest plugin commits, then rebuild and restart
make dist    # build dist/plugins.tar.gz: versionless plugin jars to extract into the production plugins dir
make deploy  # make dist, then upload it to production with Ansible
make stop
```

The server runs in the background in `dev-server/` (offline mode, everyone joining gets op and Creative), logging to `dev-server/server.log`.

`make deploy` needs Ansible and an `inventory.ini` (copy `inventory.example.ini`). It removes versioned jars of the uploaded plugins (like `MkBridge-1.1.0.jar`) from `plugins_dir`, then unpacks the archive there. The new jars load on the next restart.
