FROM swift:6.4.4 AS server
WORKDIR /src/server
COPY server/Package.swift server/Package.resolved* ./
RUN swift package resolve
COPY server/ ./
COPY scratch/watch.sh /watch.sh
ARG FLAGS=""
RUN bash /watch.sh & swift build -c release --product App $FLAGS && ls -la "$(swift build -c release $FLAGS --show-bin-path)/App"
