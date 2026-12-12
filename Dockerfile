# syntax=docker/dockerfile:1
FROM eclipse-temurin:25-jdk AS base
ARG TARGETARCH
RUN apt-get update && apt-get install -y --no-install-recommends make curl jq && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://github.com/go-task/task/releases/download/v3.55.0/task_linux_${TARGETARCH}.tar.gz | tar -xz -C /usr/local/bin task
WORKDIR /src
ENV GRADLE_OPTS=-Dorg.gradle.daemon=false
COPY Taskfile.yml ./

# One stage per plugin, each seeing only its own sources, so a change rebuilds just that plugin's jar.
# The cache mount keeps Gradle and its dependencies between image builds.
FROM base AS paper
RUN task paper

FROM base AS mkbridge
COPY plugins/mkbridge/ plugins/mkbridge/
RUN --mount=type=cache,target=/root/.gradle task jar PLUGIN=mkbridge

FROM base AS mkwarps
COPY plugins/mkwarps/ plugins/mkwarps/
RUN --mount=type=cache,target=/root/.gradle task jar PLUGIN=mkwarps

FROM base AS mkexp
COPY plugins/mkexp/ plugins/mkexp/
RUN --mount=type=cache,target=/root/.gradle task jar PLUGIN=mkexp

FROM base AS mkmaint
COPY plugins/mkmaint/ plugins/mkmaint/
RUN --mount=type=cache,target=/root/.gradle task jar PLUGIN=mkmaint

FROM base AS dchat2
COPY plugins/dchat2/ plugins/dchat2/
RUN --mount=type=cache,target=/root/.gradle task jar PLUGIN=dchat2

FROM base AS mkdevutils
COPY plugins/mkdevutils/ plugins/mkdevutils/
RUN --mount=type=cache,target=/root/.gradle task jar PLUGIN=mkdevutils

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
