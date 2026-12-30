# MoonSafeFS

**Offline, preview-first batch filename transactions, with a MoonBit planning core.**

MoonSafeFS turns requested renames into a deterministic schedule, validates portable basenames and conflicts, and can derive a reverse schedule for any verified completed prefix. The JavaScript runtime is a thin filesystem adapter: no target is overwritten, the file identity is checked, and a write-ahead journal records each operation. The preview works entirely in the browser with the same MoonBit engine and does not read your disk.

## Quick start / 快速开始

Install the [official MoonBit toolchain](https://docs.moonbitlang.com/en/latest/tutorial/tour.html) (moonc **1.0.0-rc3 or newer**) and Node.js 20+. Verify the compiler with `moonc -v` / `node scripts/check-toolchain.mjs`.

```bash
moon check --target js --deny-warn
moon test --target js
moon test --target wasm
npm run build
npm test
npm run demo
```

Open the local preview at http://127.0.0.1:8791. Select a swap, cycle, conflict or case-only rename; edit your test inputs, then step through the plan. It is a simulation, not a filesystem operation.

### Command-line workflow

Create a **disposable test folder** containing `a.txt` and `b.txt`. Make a JSON file outside it:
```json
[{"from":"a.txt","to":"b.txt"},{"from":"b.txt","to":"a.txt"}]
```

```bash
node bin/moonsafefs.mjs plan ./test-folder renames.json
node bin/moonsafefs.mjs apply ./test-folder renames.json --yes
node bin/moonsafefs.mjs undo ./test-folder --yes
```

Review the preview before applying; make backups of valuable files. The tool deliberately does not recursively process directories, delete content, or follow symlink sources. It refuses an occupied destination rather than overwriting it. Do not run against a directory another process is modifying.

### Composable rules / 组合规则

The JSON fixture `examples/review-prefix.json` selects two filenames, replaces spaces in their stems and adds a prefix. Try:

```bash
node bin/moonsafefs.mjs rules ./test-folder examples/review-prefix.json
node bin/moonsafefs.mjs apply-rules ./test-folder examples/review-prefix.json --yes
node bin/moonsafefs.mjs status ./test-folder
```

The rule operations are prefix, suffix, replace, lowercase and uppercase; filename extensions are preserved. The `status` command reports the journal and independently audited file identities without modifying anything. Use `npm run bundle-demo` after building to generate an offline HTML preview.

## MoonBit library / MoonBit 纯核心使用方式

The [Mooncakes registry module](https://mooncakes.io/docs/yhaoyuan87-art/moonsafefs) is `yhaoyuan87-art/moonsafefs`. Version 0.2.0 is publicly published; install it in another MoonBit project with:

```bash
moon add yhaoyuan87-art/moonsafefs@0.2.0
```

Import `yhaoyuan87-art/moonsafefs` as `@safefs` in your package's `moon.pkg` and call the typed `plan` API. This performs planning only; it never touches a filesystem. See [the independent consumer example](docs/CONSUMER.md).

Run the native CLI sample built into this project with `moon run cmd/main --target native`. It prints a deterministic swap plan. The Node CLI provides actual journaled execution using the compiled MoonBit engine.

## 中文概览

MoonSafeFS 是面向单个目录的批量文件重命名安全事务工具：先生成计划并检查冲突，再经显式确认执行；利用日志、身份校验和逆序操作进行回滚。浏览器演示只模拟操作，不读取磁盘；真正的执行由 Node.js 命令行适配器完成。核心算法与验证逻辑用 MoonBit 实现，支持 JS、Wasm 和 Native 目标。

## How it works

1. Validate input inventory, portable filename restrictions, exact source spelling, duplicate source/target keys and occupied destinations.
2. Stage every moving file to a unique vacant reserved name. Because all original source names become vacant, even cycles such as `A→B→C→A` and case-only renames can be committed safely.
3. Commit stage names to validated targets. For a completed prefix of length k, undo by inverting steps in reverse order.
4. Filesystem adapter records a SHA-256 and device/inode/size fingerprint per source. Each exclusive hard-link operation refuses an existing destination, verifies identity, and removes only the previous name after verifying the new one. Write-ahead intent and completed index support recovery between the link and unlink.

Planning uses maps and is expected linear in inventory and rename count, apart from name handling and temporary candidate collisions. Actual implementation cost is not a benchmark claim. The planner runs without filesystem access.

## Module structure

- `core.mbt`: MoonBit planning, validation, rollback, model and JSON interface.
- `core_test.mbt`: unit tests and exhaustive small-cycle prefix rollback tests.
- `js/`: MoonBit JavaScript export.
- `bin/`: local filesystem adapter and CLI.
- `demo/`: safe browser-only preview.
- `tests/`: host integration tests in disposable fixtures.
- `docs/ENGINEERING_NOTES.md`: engineering invariants and reproduction notes.

## Recovery and limitations

The advisory lock and journal live in the selected directory as `.moonsafefs-lock` and `.moonsafefs-journal.json`. A pending move can have two links to the same file after interruption; `undo` validates and removes only the extra link before reversing the completed prefix. An interrupted process may leave the advisory lock or temporary journal; inspect these, ensure the original process is no longer running, and retain backups before manually clearing a stale lock. Never delete unresolved recovery metadata. The tool refuses ambiguous interrupted states and does not override altered files. A completed rollback retains the journal; after reviewing it, archive the journal before running another batch.

This is a scoped initial implementation: one directory on a filesystem that supports regular-file hard links, no overwrite, no directory moves, no preexisting hard links in requested sources, no symlink sources, no network filesystem guarantees, and no safety guarantee against adversarial concurrent modification. Case folding is deliberately conservative; filesystem-specific Unicode normalization can differ and may trigger an operation refusal. The supported runtime requires Node.js; the core is reusable on MoonBit targets. Use test folders for first runs.

## License and AI transparency

License: Apache-2.0. The MoonBit toolchain template included this license; the project code is new and uses only standard libraries. AI assistance was used to design, implement, test and document this initial project. The human maintainer must review and understand the code and operating boundaries before public submission.
