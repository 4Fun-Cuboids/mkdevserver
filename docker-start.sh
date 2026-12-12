#!/bin/sh
# The server directory is a volume, so every start copies in the jars of the current image.
# There is no start.sh here, so Paper's /restart only stops the server and Docker starts it again.
set -e
mkdir -p plugins
# Only the dev image brings MkDevUtils back.
rm -f plugins/mkdevutils.jar
cp /opt/mkdevserver/plugins/*.jar plugins/
echo "eula=true" > eula.txt
printf "online-mode=false\nwhite-list=false\nenforce-whitelist=false\nop-permission-level=4\n" > server.properties
exec java -Xms1G -Xmx2G -jar /opt/mkdevserver/paper.jar --nogui
