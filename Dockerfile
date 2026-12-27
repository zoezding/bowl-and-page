# Build the web page
FROM node:24-slim AS web
WORKDIR /src/web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY openapi.yaml /src/openapi.yaml
COPY web/ ./
# The page takes its colours, the window light, the chapter stamps, its facts, the badges and the privacy pages from here
COPY design/palette.css /src/design/palette.css
COPY design/canvas/pictures/window-light-web.webp design/canvas/pictures/stamp-*.svg /src/design/canvas/pictures/
COPY content/food-facts /src/content/food-facts
COPY content/badges /src/content/badges
COPY content/pages /src/content/pages
COPY content/crisis.json content/emergency.json content/table.json /src/content/
RUN npm run build

# Compile the badge rules
FROM swift:6.4.4-slim AS policy
COPY --from=openpolicyagent/opa:1.23.0-static /opa /usr/local/bin/opa
WORKDIR /src
COPY policy/ ./policy/
COPY content/foods.json ./content/
RUN policy/build.sh

# Build the server
FROM swift:6.4.4 AS server
WORKDIR /src/server
COPY server/Package.swift server/Package.resolved* ./
RUN swift package resolve
# Sources/API links to it
COPY openapi.yaml /src/openapi.yaml
COPY server/ ./
RUN swift build -c release --product App \
    && cp "$(swift build -c release --show-bin-path)/App" /src/App

# Run it
FROM swift:6.4.4-slim
RUN useradd --system --create-home --home-dir /app bowl
WORKDIR /app
COPY --from=server --chown=bowl:bowl /src/App ./App
COPY --from=web --chown=bowl:bowl /src/web/dist ./web/dist
COPY --from=policy --chown=bowl:bowl /src/build/policy ./build/policy
COPY --chown=bowl:bowl content/ ./content/
# Swift brings time zones from 2025, when Vancouver still changed its clocks. This is late in the file, so
# that every new version of the server gets the newest ones.
RUN apt-get update && apt-get install -y --no-install-recommends tzdata-icu && rm -rf /var/lib/apt/lists/*
ENV ICU_TIMEZONE_FILES_DIR=/usr/share/zoneinfo-icu/44/le
USER bowl
# Where the links of invites lead
ENV HTTP_HOST=0.0.0.0 HTTP_PORT=8080 SITE_ADDRESS=https://bowlandpage.com
EXPOSE 8080
ENTRYPOINT ["./App"]
