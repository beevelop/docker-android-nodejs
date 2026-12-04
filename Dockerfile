# syntax=docker/dockerfile:1
ARG ANDROID_IMAGE=android-parent
FROM beevelop/android:latest@sha256:fdb2362135c8ebb2f295427a0a26a094979bc933af5fd684fea5c74c57c67262 AS android-parent
FROM ${ANDROID_IMAGE}

LABEL org.opencontainers.image.title="Beevelop Android + Node.js Image" \
      org.opencontainers.image.description="Android SDK with Node.js, npm and Yarn Classic." \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.vendor="Maik Hummel (beevelop)" \
      org.opencontainers.image.documentation="https://github.com/beevelop/docker-android-nodejs/blob/latest/README.md" \
      org.opencontainers.image.source="https://github.com/beevelop/docker-android-nodejs"

ENV NODE_VERSION=24.23.0 \
    YARN_VERSION=1.22.22

# Keep these checksums in sync with the pinned Node.js and Yarn releases.
ARG NODE_SHA256=87245483164e626bcc267117435d5642609c53df37a26cc51d9545cc9956b49a
ARG YARN_SHA256=c17d3797fb9a9115bf375e31bfd30058cac6bc9c3b8807a3d8cb2094794b51ca
ARG TARGETARCH

# Port npm 11.21.3's archive calls until Node ships npm with tar 8 support.
RUN --mount=type=bind,source=patches/npm-11.21.3-tar-8.patch,target=/tmp/npm-tar.patch \
    set -eu; \
    test "$TARGETARCH" = amd64; \
    tmp_dir="$(mktemp -d)"; \
    trap 'rm -rf "$tmp_dir"' EXIT; \
    curl --fail --silent --show-error --location --retry 3 \
        "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.gz" \
        --output "$tmp_dir/node.tar.gz"; \
    printf '%s  %s\n' "$NODE_SHA256" "$tmp_dir/node.tar.gz" | sha256sum --check --strict; \
    tar -xzf "$tmp_dir/node.tar.gz" -C /usr/local --strip-components=1 --no-same-owner; \
    test "$(npm --version)" = 11.21.3; \
    npm_dir=/usr/local/lib/node_modules/npm; \
    npm_tar_dir="$npm_dir/node_modules/tar"; \
    test "$(node -p "require('$npm_tar_dir/package.json').version")" = 7.5.22; \
    curl --fail --silent --show-error --location --retry 3 \
        https://registry.npmjs.org/tar/-/tar-8.1.2.tgz \
        --output "$tmp_dir/npm-tar.tgz"; \
    printf '%s  %s\n' cb37600ca3ea445944601b532553fdd614f6cf24f069d4730002e519c7261a1358b9c576889c928502d3752021fd863d79f2e68cd8e492db2f03085583a4a27f "$tmp_dir/npm-tar.tgz" | sha512sum --check --strict; \
    apt-get update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends patch; \
    rm -rf /var/lib/apt/lists/*; \
    patch --batch --forward --fuzz=0 -p1 -d "$npm_dir" < /tmp/npm-tar.patch; \
    rm -rf "$npm_tar_dir"; \
    mkdir "$npm_tar_dir"; \
    tar -xzf "$tmp_dir/npm-tar.tgz" -C "$npm_tar_dir" --strip-components=1 --no-same-owner; \
    curl --fail --silent --show-error --location --retry 3 \
        "https://registry.npmjs.org/yarn/-/yarn-${YARN_VERSION}.tgz" \
        --output "$tmp_dir/yarn.tgz"; \
    printf '%s  %s\n' "$YARN_SHA256" "$tmp_dir/yarn.tgz" | sha256sum --check --strict; \
    mkdir -p /opt/yarn; \
    tar -xzf "$tmp_dir/yarn.tgz" -C /opt/yarn --strip-components=1 --no-same-owner; \
    ln -s /opt/yarn/bin/yarn /usr/local/bin/yarn; \
    ln -s /opt/yarn/bin/yarn /usr/local/bin/yarnpkg; \
    test "$(node --version)" = "v${NODE_VERSION}"; \
    npm --version; \
    test "$(yarn --version)" = "$YARN_VERSION"
