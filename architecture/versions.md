# Versions

What we looked up on 24 December 2026. `server/Package.resolved` and `web/package-lock.json` hold the exact versions, and win if this page is behind.

| Server | Version |
| --- | --- |
| Swift | 6.4.4 |
| Hummingbird | 2.28.1 |
| hummingbird-postgres | 1.1 |
| postgres-nio | 1.33 |
| jwt-kit | 5.9 |
| swift-openapi-generator | 1.14 |
| swift-openapi-hummingbird | 2.1 |
| swift-opa | 0.0.13 |
| OPA, which compiles the rules | 1.23 |

| Page | Version |
| --- | --- |
| React | 19.3 |
| Vite | 8.4 |
| TypeScript | 5.9 |
| React Router | 8.5 |
| TanStack Query | 5.108 |
| openapi-typescript | 7.13 |

The server's libraries compile together, on Linux and on a Mac. For the page we built a small example: it builds, and a misspelled field stops it from compiling.

Calls to other services, such as Claude, Google and Telegram, go through [AsyncHTTPClient](https://github.com/swift-server/async-http-client).

## Held back on purpose

| What | Why |
| --- | --- |
| Hummingbird stays at 2.28.1 | From 2.29 on it needs Xcode 27, and an older Mac can't compile it |
| TypeScript stays on 5.9 | openapi-typescript 7.13 fails with TypeScript 7 |
| swift-opa is pinned to 0.0.13 | [Every release can break something](badge-engine.md#building-it) |
| Settings come from environment variables only | Reading them from the command line needs one more package option. With it, [builds hang about one time in four](https://github.com/swiftlang/swift-package-manager/issues/10955) on Swift 6.4.4 |
