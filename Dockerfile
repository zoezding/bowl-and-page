# Build the web page
FROM node:24-slim AS web
WORKDIR /src/web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY openapi.yaml /src/openapi.yaml
COPY web/ ./
RUN npm run build

# Build the server
FROM swift:6.4.4 AS server
WORKDIR /src/server
COPY server/Package.swift server/Package.resolved* ./
RUN swift package resolve
COPY server/ ./
RUN swift build -c release --product App \
    && cp "$(swift build -c release --show-bin-path)/App" /src/App

# Run it
FROM swift:6.4.4-slim
RUN useradd --system --create-home --home-dir /app bowl
WORKDIR /app
COPY --from=server --chown=bowl:bowl /src/App ./App
COPY --from=web --chown=bowl:bowl /src/web/dist ./public
USER bowl
EXPOSE 8080
ENTRYPOINT ["./App"]
CMD ["--http-host", "0.0.0.0", "--http-port", "8080"]
