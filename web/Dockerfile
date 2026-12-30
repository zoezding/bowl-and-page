# The site without a server. App Platform takes the files in /src/web/dist and stops the rest. The folder to build it
# from is the top one: docker build -f web/Dockerfile .
FROM node:24-slim
WORKDIR /src/web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY openapi.yaml /src/openapi.yaml
COPY design/ /src/design/
COPY content/ /src/content/
COPY web/ ./
RUN npm run build:book && npm run pictures
