// Learn more about moon.mod configuration:
// https://docs.moonbitlang.com/en/latest/toolchain/moon/module.html
//
// To add a dependency, run this command in your terminal:
//   moon add moonbitlang/x
//
// Or manually declare it in `import`, for example:
// import {
//   "moonbitlang/x@0.4.6",
// }

name = "yhaoyuan87-art/moonsafefs"

version = "0.2.0"

readme = "README.mbt.md"

repository = "https://github.com/yhaoyuan87-art/MoonSafeFS"

license = "Apache-2.0"

keywords = [ "filesystem", "rename", "transaction", "rollback" ]

preferred_target = "wasm"

description = "Preview-first filename transaction planner with deterministic collision checks, reverse schedules and identity auditing."
