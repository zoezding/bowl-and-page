# Versions

What we looked up on 24 December 2026. `server/Package.resolved` and `web/package-lock.json` hold the exact versions, and win if this page is behind.

| Server | Version |
| --- | --- |
| Swift | 6.4.4 |
| Hummingbird | 2.28.1 |
| hummingbird-postgres | 1.1 |
| postgres-nio | 1.33 |
| postgres-migrations | 1.2 |
| swift-crypto | 5.4 |
| swift-nio-ssl | 2.39 |
| swift-service-lifecycle | 2.13 |
| jwt-kit | 5.9 |
| swift-openapi-generator | 1.14 |
| swift-openapi-runtime | 1.13 |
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

## Why we need each library

A new one gets a line here in the pull request that adds it.

| Library | Why |
| --- | --- |
| Hummingbird, with hummingbird-postgres and postgres-nio | The server itself, and talking to PostgreSQL |
| [postgres-migrations](https://github.com/hummingbird-project/postgres-migrations) | Changes the tables when the server starts, and remembers what it did |
| [swift-nio-ssl](https://github.com/apple/swift-nio-ssl) | Checks the certificate of the database. postgres-nio needs it anyway |
| [swift-service-lifecycle](https://github.com/swift-server/swift-service-lifecycle) | Runs our [jobs](jobs.md) beside the site, and stops them with it. Hummingbird needs it anyway |
| [swift-crypto](https://github.com/apple/swift-crypto) | Hashes the codes of invites and the sign-in cookies. postgres-nio needs it anyway |
| swift-openapi-generator, with its runtime and swift-openapi-hummingbird | Swift types and routes from `openapi.yaml` |
| jwt-kit | Checks that a sign-in really comes from Google |
| [AsyncHTTPClient](https://github.com/swift-server/async-http-client) | Calls Claude, Google and Telegram |
| swift-opa | Runs the badge rules |
| React Router and TanStack Query | Pages with their own address, and keeping what they show up to date |
| openapi-typescript | TypeScript types from `openapi.yaml` |
| [resvg-js](https://github.com/thx/resvg-js) | Turns the drawings of the badges into PNG for [Telegram](telegram.md), while the image is built |
| `@fontsource-variable/literata` | Our own copy of the font, so Google doesn't learn who visits |
| Playwright, for tests only. Not in use yet | [Walks the whole way](testing.md) in a real browser, once friends use the site |

## Held back on purpose

| What | Why |
| --- | --- |
| Hummingbird stays at 2.28.1 | From 2.29 on it needs Xcode 27, and an older Mac can't compile it |
| TypeScript stays on 5.9 | openapi-typescript 7.13 fails with TypeScript 7 |
| swift-opa is pinned to 0.0.13 | [Every release can break something](badge-engine.md#building-it) |
| Settings come from environment variables only | Reading them from the command line needs one more package option. With it, [builds hang about one time in four](https://github.com/swiftlang/swift-package-manager/issues/10955) on Swift 6.4.4 |
