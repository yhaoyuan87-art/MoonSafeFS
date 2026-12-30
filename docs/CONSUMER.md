# Install and use the MoonBit library

The package is a pure planner; it does not access the filesystem. The examples use disposable names and a swap to illustrate cycle handling.

```bash
moon new safefs_example --user example
cd safefs_example
moon add yhaoyuan87-art/moonsafefs@0.2.0
```

Replace `cmd/main/moon.pkg` with:

```moonbit
import {
  "yhaoyuan87-art/moonsafefs" @safefs,
}

pkgtype(kind: "executable")
```

Replace `cmd/main/main.mbt` with:

```moonbit
///|
fn main {
  let request : @safefs.Request = {
    inventory: ["a.txt", "b.txt"],
    renames: [{ from: "a.txt", to: "b.txt" }, { from: "b.txt", to: "a.txt" }],
  }
  let result = @safefs.plan(request)
  println(result.valid)
  println(result.steps.length())
}
```

`moon run cmd/main --target native` prints `true` then `4`. The four steps stage both original names, then commit both destinations, avoiding a destructive overwrite. The result contains executable steps only if `valid` is true. An invalid plan returns diagnostics instead. Consult the library's public generated interface and `core.mbt` for typed APIs. For actual disk operations, follow the separately documented Node.js CLI in the repository and start with a disposable folder.
