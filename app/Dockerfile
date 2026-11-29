FROM debian:bookworm-slim AS build
ARG FLUTTER_VERSION=3.27.1
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils zip libglu1-mesa \
    && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"
WORKDIR /src
COPY pubspec.yaml pubspec.lock* ./
RUN flutter pub get
COPY . .
RUN curl --fail --location --silent --show-error \
      https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-2.9.4/sqlite3.wasm \
      --output web/sqlite3.wasm \
    && echo "922a76b182b6af69b030c8e2fdd3283ecc8e827248b20e4b1f3f3db170b52117  web/sqlite3.wasm" | sha256sum --check \
    && dart compile js -O4 web/drift_worker.dart -o web/drift_worker.dart.js
RUN flutter build web --release

FROM nginx:1.27.4-alpine
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/build/web /usr/share/nginx/html
EXPOSE 80
