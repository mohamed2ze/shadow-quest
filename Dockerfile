# syntax=docker/dockerfile:1
FROM debian:bookworm-slim AS toolchain
ARG TARGETARCH
ENV XDG_DATA_HOME=/opt/godot-data
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl unzip \
    && rm -rf /var/lib/apt/lists/*
RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) godot_arch=x86_64; editor_sha=d0bc2113065e481c9c2c2b2c37daa4e8be3fe9e27f0ab9ab0b6096e9a37907f3 ;; \
      arm64) godot_arch=arm64; editor_sha=90c70382eee1542904bf507b9bdc6e62a230ac73fd214bf3887a9e0a4d85aeed ;; \
      *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    downloads='https://downloads.godotengine.org/?version=4.6.3&flavor=stable'; \
    curl -fsSL --retry 3 "$downloads&slug=linux.$godot_arch.zip" -o /tmp/godot.zip; \
    curl -fsSL --retry 3 "$downloads&slug=export_templates.tpz" -o /tmp/templates.tpz; \
    printf '%s  %s\n' "$editor_sha" /tmp/godot.zip \
      3fbe2c0e2dec9d537ab9ec97bcf8da91dcf23357fc51f67092dd068d839290a8 /tmp/templates.tpz \
      | sha256sum -c -; \
    unzip -q /tmp/godot.zip -d /tmp; \
    install "/tmp/Godot_v4.6.3-stable_linux.$godot_arch" /usr/local/bin/godot; \
    mkdir -p "$XDG_DATA_HOME/godot/export_templates/4.6.3.stable"; \
    unzip -jq /tmp/templates.tpz 'templates/web_nothreads_release.zip' \
      -d "$XDG_DATA_HOME/godot/export_templates/4.6.3.stable"; \
    rm -f /tmp/godot.zip /tmp/templates.tpz "/tmp/Godot_v4.6.3-stable_linux.$godot_arch"

FROM toolchain AS build
RUN apt-get update \
    && apt-get install -y --no-install-recommends fontconfig fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/* \
    && install -d -o 65532 -g 65532 /game /web /home/godot "$XDG_DATA_HOME/godot/app_userdata"
ENV HOME=/home/godot
WORKDIR /game
COPY --chown=65532:65532 project.godot export_presets.cfg main.tscn *.gd *.gd.uid ./
COPY --chown=65532:65532 assets/ ./assets/
COPY --chown=65532:65532 tests/ ./tests/
USER 65532:65532
RUN godot --headless --editor --import --quit \
    && godot --headless --script res://tests/smoke.gd \
    && godot --headless --export-release Web /web/index.html \
    && test -s /web/index.wasm \
    && test -s /web/index.pck \
    && mkdir /web/licenses \
    && cp assets/*-LICENSE.txt /web/licenses/

FROM scratch AS web-export
COPY --from=build /web/ /

FROM caddy:2.11.9-alpine@sha256:003a97808e781aa9f7e75cc2f43d34d461099031faf5e20faefb9f61126836f0
COPY --from=web-export / /srv/
USER 65532:65532
EXPOSE 8080
CMD ["caddy", "file-server", "--root", "/srv", "--listen", ":8080"]
