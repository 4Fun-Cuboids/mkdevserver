# MkDevServer

PaperMC 26.3 development server running all Cuboids plugins (MkBridge, MkWarps, MkExp, MkMaint, dChat) from git submodules.

Requires JDK 25 (`java` on `PATH`), `make`, `curl`, and `jq`.

```sh
git clone --recurse-submodules https://github.com/4fun-cuboids/mkdevserver
make watch   # build everything, start the server, rebuild and restart on plugin source changes
make server  # build what changed and (re)start the server once
make update  # pull mkdevserver and the latest plugin commits, then rebuild and restart
make dist    # build dist/plugins.tar.gz: versionless plugin jars to extract into the production plugins dir
make stop
```

The server runs in the background in `dev-server/` (offline mode, everyone joining gets op and Creative), logging to `dev-server/server.log`.
