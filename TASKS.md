# v3 work log

Findings from the December 2026 audit and the task that resolves each one.
One commit per task. Evidence is Lenco's published v2 reference and
unauthenticated route probes of `sandbox.lenco.co` (404 = no such route,
401 = route exists).

## Findings

| # | Severity | Finding | Task |
|---|---|---|---|
| F1 | Critical | Sandbox host `sandbox-api.lenco.co` does not exist in DNS. The real host is `sandbox.lenco.co`. (Issue #1) | T3 |
| F2 | Critical | Once `close()` is called, every later request fails with "Client is already closed". (Issue #1) | T3 |
| F3 | Critical | Card payments send the raw card number. Lenco requires a JWE `encryptedPayload`. | T6 |
| F4 | Critical | POSTs that move money are retried after timeouts and 5xx. If the first attempt went through, the retry reports a false "Duplicate reference" failure. | T3 |
| F5 | Critical | README says amounts are in minor units. Lenco takes major units, so following it charges 100x. | T5, T9 |
| F6 | Critical | Models parse fields Lenco does not return (`createdAt` on collections, `bankAccount` on accounts, `Bank.code`), so real responses throw. | T4 |
| F7 | High | Requests send fields Lenco does not accept: `recipientBankCode`, `merchantId`, `toAccountId`, `bankCode`, `limit`, `startDate`. | T5 |
| F8 | High | `virtual-accounts` and every `lenco-money` route return 404 on v2. | T2 |
| F9 | High | v1 services call v2 or invented paths under `/access/v1`, so they cannot work. | T2 |
| F10 | High | Debug logs, on by default in sandbox, print unredacted bodies. | T3 |
| F11 | High | `status: false` throws a bare `Exception`, which `on LencoException` misses. HTML 5xx pages are reported as parse errors and not retried. | T3 |
| F12 | High | A fresh clone does not compile: generated files are git-ignored and CI never generates them. | T2, T4 |
| F13 | Medium | Pagination `meta`, fees, settlement and failure reasons are dropped. | T4 |
| F14 | Medium | Two copies of the HTTP client, two of every service, and unused repository and data-source layers. | T2, T3 |
| F15 | Medium | Tests mock the wrong shapes, so they pass while the SDK is broken. | T1, T5 |
| F16 | Medium | The bank cache is static, so it is shared between sandbox and production clients. | T5 |
| F17 | Medium | No webhook verification. | T6 |
| F18 | Low | pub.dev score is 150/160: `equatable ^2` blocks 3.0.0. README links to missing `docs/` files. | T4, T9 |
| F19 | Info | Live keys can require IP whitelisting, and Lenco says never to call the API from a frontend. Apps need a way to go through their own backend. | T3, T7 |

## Tasks

- [x] T0 Audit and this file
- [x] T1 Snapshot Lenco's v2 spec, with a tool that detects drift
- [x] T2 Remove code that cannot work (v1, 404 routes, unused layers, code generation)
- [x] T3 One HTTP client: correct hosts, safe retries, reusable after close, redacted logs, typed errors
- [x] T4 Models that match real responses and keep the raw JSON
- [ ] T5 Services with exact request parity, checked against the spec snapshot
- [ ] T6 Card encryption (JWE) and webhook verification
- [ ] T7 Optional checkout UI, replaceable down to each part
- [ ] T8 End-to-end tests: local fake Lenco server, plus a sandbox suite that needs a key
- [ ] T9 Example, docs, author URL, changelog, version
- [ ] T10 Guardrails: strict lints, CI, coverage floor, pana score, scheduled drift check
- [ ] T11 Final review and pull request
