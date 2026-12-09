# syntax=docker/dockerfile:1
ARG ANDROID_IMAGE=android-parent
FROM beevelop/android:latest@sha256:a98a710ab44ee84cb42c73f2c417aabd39705e2fcdd6d8a64cc089661071416f AS android-parent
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

# Preserve the npm version bundled with Node.js for this release.
RUN set -eu; \
    test "$TARGETARCH" = amd64; \
    tmp_dir="$(mktemp -d)"; \
    trap 'rm -rf "$tmp_dir"' EXIT; \
    curl --fail --silent --show-error --location --retry 3 \
        "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.gz" \
        --output "$tmp_dir/node.tar.gz"; \
    printf '%s  %s\n' "$NODE_SHA256" "$tmp_dir/node.tar.gz" | sha256sum --check --strict; \
    tar -xzf "$tmp_dir/node.tar.gz" -C /usr/local --strip-components=1 --no-same-owner; \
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
