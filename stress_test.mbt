///|
/// Deterministic generated cases, each validating identity provenance and
/// rollback at selected boundaries. This is a repeatable regression, not a
/// claim of statistically random coverage.
test "large cycles and fixed-seed randomized permutations" {
  let mut seed : UInt32 = 20261228U
  for n in [2, 3, 5, 8, 16, 32, 64] {
    let names : Array[String] = []
    for i in 0..<n {
      names.push("file_\{i}.txt")
    }
    for _ in 0..<8 {
      let order = names.copy()
      for i = n - 1; i > 0; i = i - 1 {
        seed = seed * 1664525U + 1013904223U
        let j = (seed % (i + 1).reinterpret_as_uint()).reinterpret_as_int()
        let t = order[i]
        order[i] = order[j]
        order[j] = t
      }
      let ops : Array[@moonsafefs.Rename] = []
      for i in 0..<n {
        ops.push({ from: names[i], to: order[i], })
      }
      let req : @moonsafefs.Request = { inventory: names, renames: ops, }
      let p = @moonsafefs.plan(req)
      assert_true(p.valid)
      let result = @moonsafefs.audit_prefix(req, p, p.steps.length())
      assert_true(result.ok)
      for op in ops {
        assert_true(
          result.identities.contains({ name: op.to, original: op.from, }),
        )
      }
      for k in [0, p.steps.length() / 2, p.steps.length()] {
        let intermediate = @moonsafefs.simulate(names, p.steps[:k].to_owned()).unwrap()
        let recovered = @moonsafefs.simulate(
          intermediate,
          @moonsafefs.rollback_prefix(p, k).unwrap(),
        ).unwrap()
        let baseline = @moonsafefs.simulate(names, []).unwrap()
        assert_eq(recovered, baseline)
      }
    }
  }
}

///|
test "one thousand files, long cycle and vacant stage names" {
  let names : Array[String] = []
  for i in 0..<1000 {
    names.push("item_\{i}.png")
  }
  let ops : Array[@moonsafefs.Rename] = []
  for i in 0..<1000 {
    ops.push({ from: names[i], to: names[(i + 1) % 1000], })
  }
  let req : @moonsafefs.Request = { inventory: names, renames: ops, }
  let p = @moonsafefs.plan(req)
  assert_true(p.valid)
  assert_eq(p.steps.length(), 2000)
  assert_true(@moonsafefs.audit_prefix(req, p, 2000).ok)
}
