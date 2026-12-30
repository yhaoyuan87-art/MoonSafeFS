///|
test "swap and rollback" {
  let req : @moonsafefs.Request = {
    inventory: ["a.txt", "b.txt", "keep"],
    renames: [{ from: "a.txt", to: "b.txt", }, { from: "b.txt", to: "a.txt", }],
  }
  let p = @moonsafefs.plan(req)
  assert_true(p.valid)
  assert_eq(p.steps.length(), 4)
  assert_eq(
    @moonsafefs.simulate(req.inventory, p.steps),
    Some(["a.txt", "b.txt", "keep"]),
  )
  for i in 0..<=p.steps.length() {
    let prefix = p.steps[:i].to_owned()
    let current = @moonsafefs.simulate(req.inventory, prefix).unwrap()
    let rolled = @moonsafefs.rollback_prefix(p, i).unwrap()
    assert_eq(
      @moonsafefs.simulate(current, rolled),
      Some(["a.txt", "b.txt", "keep"]),
    )
  }
}

///|
test "case change and chain" {
  let req : @moonsafefs.Request = {
    inventory: ["a", "B"],
    renames: [{ from: "a", to: "A", }, { from: "B", to: "c", }],
  }
  let p = @moonsafefs.plan(req)
  assert_true(p.valid)
  assert_eq(@moonsafefs.simulate(req.inventory, p.steps), Some(["A", "c"]))
}

///|
test "occupied and duplicate destinations" {
  let p = @moonsafefs.plan({
    inventory: ["a", "b", "c"],
    renames: [{ from: "a", to: "c", }, { from: "b", to: "C", }],
  })
  assert_false(p.valid)
  assert_eq(p.steps.length(), 0)
  assert_true(p.diagnostics.length() >= 2)
}

///|
test "reject unsafe names" {
  for
    value in [
      "../a", "a/b", "a\\b", "NUL.txt", "LPT1", "x.", "x ", "a:b", ".moonsafefs-lock",
      "", "..",
    ] {
    assert_true(@moonsafefs.validate_name(value) is Some(_))
  }
  assert_eq(@moonsafefs.validate_name("课程复习.pdf"), None)
}

///|
test "exact source spelling and missing" {
  let p = @moonsafefs.plan({
    inventory: ["A"],
    renames: [{ from: "a", to: "b", }, { from: "z", to: "x", }],
  })
  assert_false(p.valid)
  assert_eq(p.diagnostics.length(), 2)
}

///|
test "long cycle and reserved temp" {
  let req : @moonsafefs.Request = {
    inventory: ["a", "b", "c", ".moonsafefs-stage-0"],
    renames: [
      { from: "a", to: "b", },
      { from: "b", to: "c", },
      { from: "c", to: "a", },
    ],
  }
  let p = @moonsafefs.plan(req)
  assert_true(p.valid)
  assert_eq(p.steps[0].to, ".moonsafefs-stage-1")
  assert_eq(
    @moonsafefs.simulate(req.inventory, p.steps),
    Some([".moonsafefs-stage-0", "a", "b", "c"]),
  )
}

///|
test "invalid json" {
  assert_true(@moonsafefs.plan_json("{").contains("invalid_json_request"))
}

///|
test "no-op and range guard" {
  let p = @moonsafefs.plan({
    inventory: ["a"],
    renames: [{ from: "a", to: "a", }],
  })
  assert_true(p.valid)
  assert_eq(p.steps.length(), 0)
  assert_true(@moonsafefs.rollback_prefix(p, 1) is None)
}

///|
test "exhaustive three-file permutation prefixes" {
  let names = ["a", "b", "c"]
  let orders = [
    ["a", "b", "c"],
    ["a", "c", "b"],
    ["b", "a", "c"],
    ["b", "c", "a"],
    ["c", "a", "b"],
    ["c", "b", "a"],
  ]
  for order in orders {
    let ops : Array[@moonsafefs.Rename] = []
    for i in 0..<3 {
      ops.push({ from: names[i], to: order[i], })
    }
    let p = @moonsafefs.plan({ inventory: names, renames: ops, })
    assert_true(p.valid)
    for i in 0..<=p.steps.length() {
      let state = @moonsafefs.simulate(names, p.steps[:i].to_owned()).unwrap()
      assert_eq(
        @moonsafefs.simulate(state, @moonsafefs.rollback_prefix(p, i).unwrap()),
        Some(names),
      )
    }
  }
}

///|
test "no-op destination cannot be stolen" {
  let p = @moonsafefs.plan({
    inventory: ["x", "y"],
    renames: [{ from: "x", to: "x", }, { from: "y", to: "x", }],
  })
  assert_false(p.valid)
}

///|
test "duplicate source and case-alias inventory" {
  let p = @moonsafefs.plan({
    inventory: ["a", "A"],
    renames: [{ from: "a", to: "n", }, { from: "a", to: "m", }],
  })
  assert_false(p.valid)
  assert_eq(p.steps.length(), 0)
}

///|
test "acyclic path moves and leaves unrelated entries" {
  let req : @moonsafefs.Request = {
    inventory: ["a", "b", "untouched"],
    renames: [{ from: "a", to: "b", }, { from: "b", to: "c", }],
  }
  let p = @moonsafefs.plan(req)
  assert_eq(
    @moonsafefs.simulate(req.inventory, p.steps),
    Some(["b", "c", "untouched"]),
  )
}

///|
test "json round-trip and duplicate keys" {
  assert_true(
    @moonsafefs.plan_json(
      "{\"inventory\":[\"a\"],\"renames\":[{\"from\":\"a\",\"to\":\"b\"}]}",
    ).contains("\"valid\":true"),
  )
  assert_true(
    @moonsafefs.plan_json("{\"inventory\":[],\"inventory\":[],\"renames\":[]}").contains(
      "invalid_json_request",
    ),
  )
}

///|
test "UTF-8 component budget and hidden directional controls" {
  let long_name = String::from_iter(Array::make(81, '中').iter())
  assert_eq(@moonsafefs.validate_name(long_name), Some("name_too_long"))
  let valid_name = String::from_iter(Array::make(79, '中').iter())
  assert_eq(@moonsafefs.validate_name(valid_name), None)
  assert_eq(@moonsafefs.validate_name("invoice\u202epdf"), Some("invalid_char"))
  assert_eq(@moonsafefs.validate_name("CON .txt"), Some("reserved_device"))
}
