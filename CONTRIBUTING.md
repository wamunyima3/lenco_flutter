# Contributing

Bug reports and pull requests are welcome. For a large change, open an issue
first so we can agree on the approach.

## Set up

```bash
flutter pub get
```

There is no code generation.

## Before you open a pull request

```bash
dart format .
dart analyze --fatal-infos
flutter test
dart run tool/check_docs.dart
```

CI runs the same checks, plus a pub.dev score check and a coverage floor.

## Branches

Changes move in one direction: `dev`, then `staging`, then `main`.

| Branch | What it holds | Merge from |
|---|---|---|
| `dev` | Finished work. Open your pull request here | Feature branches |
| `staging` | The next release, being tested with the sandbox | `dev` |
| `main` | What is published, or about to be | `staging` |

Use a merge commit, not a squash, from `dev` to `staging` and from `staging` to
`main`. Squashing makes the branches drift apart and conflict later.

## How the code is organized

| Path | What it holds |
|---|---|
| `lib/src/client` | Configuration, HTTP, retries |
| `lib/src/services` | One class per group of endpoints |
| `lib/src/models` | Responses, as typed views of the raw JSON |
| `lib/src/crypto` | Card encryption and webhook signatures |
| `lib/src/ui` | The optional checkout. Nothing else may import it |
| `test/fixtures/lenco_v2_spec.json` | Lenco's published API, as data |
| `test/e2e` | Whole payments against a local server or the sandbox |

## Rules that keep the SDK reliable

- **Lenco's reference is the source of truth.** `test/contract_test.dart`
  compares every request with the snapshot. When Lenco changes its docs, run
  `dart run tool/sync_api_spec.dart` and update the SDK to match.
- **Never retry a request that may have moved money.**
- **Never break on new data.** Read JSON with `JsonReader`, give enums an
  `unknown` value and keep `raw`.
- **Add a test that fails without your change.**
- **Keep it small.** Prefer deleting code to adding options.

## Sandbox tests

These need a sandbox key from Lenco, and never touch the live API:

```bash
LENCO_SANDBOX_KEY=... flutter test test/e2e/sandbox_test.dart
```

Never commit a key.

## Releasing

1. Update `version` in `pubspec.yaml` and add a section to `CHANGELOG.md`.
2. Merge `dev` into `staging`, and run the sandbox tests there.
3. Merge `staging` into `main` with CI passing.
4. Run `flutter pub publish`.
