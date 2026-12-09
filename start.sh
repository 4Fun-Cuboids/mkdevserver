#!/bin/sh
# Paper's /restart runs this too (restart-script in spigot.yml), so it records its own pid for `make stop`.
cd "$(dirname "$0")"
echo $$ > server.pid
exec java -Xms1G -Xmx2G -jar paper.jar --nogui > server.log 2>&1
