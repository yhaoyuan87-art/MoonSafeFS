# Verification record

Local test date: 2026-12-28 (Beijing). Linux x86_64.
Moon 0.1.20261218; moonc v1.0.0-rc3+59b6157b9.

- MoonBit JS target: 22/22 tests passed.
- MoonBit Wasm target: 22/22 tests passed.
- MoonBit native target: 22/22 tests passed.
- Node.js: 16/16 tests passed (actual CLI, host filesystem transactions in isolated temporary directories, and demo control script against the actual compiled MoonBit functions).
- Recovery matrix: 8 forward and 8 reverse fault-injection windows, spanning all steps of a swap schedule, all recovered the original file contents.
- Stress regression covers 56 fixed-seed permutations plus a 1000-file cycle (2000 steps) with identity audit; no speed claim is made.
- Production JS build and offline bundle succeeded. The browser script test uses a minimal DOM fixture, not full visual browser automation. Cross-platform GitHub Actions is provided; refer to the live repository's Actions results rather than treating the CI configuration as evidence of a successful run.
- No claim of third-party adoption, performance superiority, guaranteed acceptance or prize.

Before use, review operating constraints, open the standalone preview, and practice with disposable test files. Understand the distinction between planning, auditing, host execution and reverse recovery.

## 2026-12-31 release preparation (Beijing)

- On Linux x86_64, the official stable toolchain reported `moonc v1.0.0-rc3+59b6157b9`, `moon 0.1.20261218`; Node.js v24.24.0. The minimum compiler checker passed.
- After switching to the release namespace, `moon check --target js --deny-warn`, `moon info`, `moon fmt`, all three target test suites (22/22 each), native example (valid four-step swap), release JS build, offline bundle and Node test suite (16/16) passed.
- `moon package --list` completed. We extracted the generated package archive into a separate workspace and built the independent typed consumer from `docs/CONSUMER.md`; it printed `true` and `4`. This is a local package-consumer check, not evidence of a remote registry publication.
- The required GitHub workflow now runs Linux and Windows checks, builds, all target tests, native sample, host tests and package assembly, with a manually runnable macOS compatibility workflow. The prior macOS hosted-runner acquisition failure is a CI infrastructure issue, not an asserted macOS test pass. Check the new live Actions run for actual results.

## Registry verification

- Public 0.2.0 publication on 2026-12-31 (Beijing) returned HTTP 200 after dry-run validation and the registry's extracted-package checks. `moon view yhaoyuan87-art/moonsafefs` reported 0.2.0, Apache-2.0 and this repository URL. The public documentation route returned HTTP 200.
- On a fresh separate project with no local path dependency, `moon add yhaoyuan87-art/moonsafefs@0.2.0` downloaded the real registry distribution. The consumer reproduced the valid four-step swap (`true`, `4`), then exited successfully.
- Registry: https://mooncakes.io/docs/yhaoyuan87-art/moonsafefs
