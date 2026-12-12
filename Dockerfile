# syntax=docker/dockerfile:1
FROM eclipse-temurin:25-jdk AS base
RUN apt-get update && apt-get install -y --no-install-recommends make curl jq && rm -rf /var/lib/apt/lists/*
WORKDIR /src
ENV GRADLE_OPTS=-Dorg.gradle.daemon=false
COPY Makefile ./

# One stage per plugin, each seeing only its own sources, so a change rebuilds just that plugin's jar.
# The cache mount keeps Gradle and its dependencies between image builds.
FROM base AS paper
RUN make dev-server/paper.jar

FROM base AS mkbridge
COPY plugins/mkbridge/ plugins/mkbridge/
RUN --mount=type=cache,target=/root/.gradle make dev-server/plugins/mkbridge.jar

FROM base AS mkwarps
COPY plugins/mkwarps/ plugins/mkwarps/
RUN --mount=type=cache,target=/root/.gradle make dev-server/plugins/mkwarps.jar

FROM base AS mkexp
COPY plugins/mkexp/ plugins/mkexp/
RUN --mount=type=cache,target=/root/.gradle make dev-server/plugins/mkexp.jar

FROM base AS mkmaint
COPY plugins/mkmaint/ plugins/mkmaint/
RUN --mount=type=cache,target=/root/.gradle make dev-server/plugins/mkmaint.jar

FROM base AS dchat2
COPY plugins/dchat2/ plugins/dchat2/
RUN --mount=type=cache,target=/root/.gradle make dev-server/plugins/dchat2.jar

FROM base AS mkdevutils
COPY plugins/mkdevutils/ plugins/mkdevutils/
RUN --mount=type=cache,target=/root/.gradle make dev-server/plugins/mkdevutils.jar

FROM eclipse-temurin:25-jre AS release
COPY docker-start.sh /opt/mkdevserver/
COPY --from=paper /src/dev-server/paper.jar /opt/mkdevserver/
COPY --from=mkbridge /src/dev-server/plugins/ /opt/mkdevserver/plugins/
COPY --from=mkwarps /src/dev-server/plugins/ /opt/mkdevserver/plugins/
COPY --from=mkexp /src/dev-server/plugins/ /opt/mkdevserver/plugins/
COPY --from=mkmaint /src/dev-server/plugins/ /opt/mkdevserver/plugins/
COPY --from=dchat2 /src/dev-server/plugins/ /opt/mkdevserver/plugins/
WORKDIR /server
EXPOSE 25565
ENTRYPOINT ["/opt/mkdevserver/docker-start.sh"]

# The default image: release plus MkDevUtils.
FROM release AS dev
COPY --from=mkdevutils /src/dev-server/plugins/ /opt/mkdevserver/plugins/
