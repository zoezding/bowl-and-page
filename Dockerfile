# Build the web page
FROM node:24-slim AS web
WORKDIR /src/web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY openapi.yaml /src/openapi.yaml
COPY web/ ./
# The page takes its colours, the window light, its facts, the badges and the privacy pages from here
COPY design/palette.css /src/design/palette.css
COPY design/canvas/pictures/window-light-web.webp /src/design/canvas/pictures/window-light-web.webp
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
USER bowl
# Where the links of invites lead
ENV HTTP_HOST=0.0.0.0 HTTP_PORT=8080 SITE_ADDRESS=https://bowlandpage.com
EXPOSE 8080
ENTRYPOINT ["./App"]
