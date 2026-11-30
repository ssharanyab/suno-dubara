# Stage 1: build the Flutter web bundle with a pinned SDK (official git tag, no third-party images).
FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.29.2
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils zip libglu1-mesa \
    && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"
ENV TAR_OPTIONS="--no-same-owner"
RUN flutter config --no-analytics && flutter precache --web
WORKDIR /src
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
# sqlite3.wasm must match the locked sqlite3 package (2.9.4); verify the checked-in file.
RUN echo "922a76b182b6af69b030c8e2fdd3283ecc8e827248b20e4b1f3f3db170b52117  web/sqlite3.wasm" | sha256sum --check \
    && flutter build web --release

# Stage 2: serve with Nginx and proxy /api/ to the backend.
FROM nginx:1.27.4-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/build/web /usr/share/nginx/html
EXPOSE 80
