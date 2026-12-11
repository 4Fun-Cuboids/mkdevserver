# syntax=docker/dockerfile:1
FROM eclipse-temurin:25-jdk AS build
RUN apt-get update && apt-get install -y --no-install-recommends make curl jq && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY . .
# The cache mount keeps Gradle and its dependencies between image builds.
RUN --mount=type=cache,target=/root/.gradle GRADLE_OPTS=-Dorg.gradle.daemon=false make build

FROM eclipse-temurin:25-jre
COPY --from=build /src/dev-server/paper.jar /opt/mkdevserver/
COPY --from=build /src/dev-server/plugins/ /opt/mkdevserver/plugins/
COPY docker-start.sh /opt/mkdevserver/
WORKDIR /server
EXPOSE 25565
ENTRYPOINT ["/opt/mkdevserver/docker-start.sh"]
