# syntax=docker/dockerfile:1
# Dev container for Shadow Quest: Godot editor + GDScript LSP, no export tooling.
FROM debian:bookworm-slim

ARG TARGETARCH
ENV XDG_DATA_HOME=/opt/godot-data
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates curl unzip git fontconfig fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*

RUN set -eu; \
    case "$TARGETARCH" in \
      amd64) godot_arch=x86_64; editor_sha=d0bc2113065e481c9c2c2b2c37daa4e8be3fe9e27f0ab9ab0b6096e9a37907f3 ;; \
      arm64) godot_arch=arm64; editor_sha=90c70382eee1542904bf507b9bdc6e62a230ac73fd214bf3887a9e0a4d85aeed ;; \
      *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    downloads='https://downloads.godotengine.org/?version=4.6.3&flavor=stable'; \
    curl -fsSL --retry 3 "$downloads&slug=linux.$godot_arch.zip" -o /tmp/godot.zip; \
    printf '%s  %s\n' "$editor_sha" /tmp/godot.zip | sha256sum -c -; \
    unzip -q /tmp/godot.zip -d /tmp; \
    install "/tmp/Godot_v4.6.3-stable_linux.$godot_arch" /usr/local/bin/godot; \
    rm -f /tmp/godot.zip "/tmp/Godot_v4.6.3-stable_linux.$godot_arch"

ARG USERNAME=vscode
ARG USER_UID=1000
ARG USER_GID=1000
RUN groupadd --gid "$USER_GID" "$USERNAME" \
    && useradd --uid "$USER_UID" --gid "$USER_GID" --create-home --shell /bin/bash "$USERNAME" \
    && mkdir -p "$XDG_DATA_HOME" \
    && chown -R "$USERNAME:$USERNAME" "$XDG_DATA_HOME"

WORKDIR /game
USER $USERNAME
