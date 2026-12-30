///|
test "apply ordered rules to filename stem" {
  let result = @moonsafefs.transform({
    inventory: ["Lecture 1.PDF", "notes.txt", ".env"],
    selected: ["Lecture 1.PDF", ".env"],
    rules: [
      { mode: "replace", value: " ", replacement: "_", },
      { mode: "lowercase", value: "", replacement: "", },
      { mode: "prefix", value: "2026_", replacement: "", },
      { mode: "suffix", value: "_review", replacement: "", },
    ],
  })
  assert_true(result.plan.valid)
  assert_eq(result.renames[0].to, "2026_lecture_1_review.PDF")
  assert_eq(result.renames[1].to, "2026_.env_review")
  assert_eq(result.plan.steps.length(), 4)
}

///|
test "rules reject resulting collisions" {
  let r = @moonsafefs.transform({
    inventory: ["A.txt", "a_.txt"],
    selected: ["A.txt", "a_.txt"],
    rules: [
      { mode: "replace", value: "_", replacement: "", },
      { mode: "lowercase", value: "", replacement: "", },
    ],
  })
  assert_false(r.plan.valid)
  assert_eq(r.plan.steps.length(), 0)
}

///|
test "rule validation and unknown selector" {
  assert_false(
    @moonsafefs.transform({
      inventory: ["a"],
      selected: ["a"],
      rules: [{ mode: "replace", value: "", replacement: "b", }],
    }).plan.valid,
  )
  assert_false(
    @moonsafefs.transform({
      inventory: ["a"],
      selected: ["missing"],
      rules: [],
    }).plan.valid,
  )
  assert_false(
    @moonsafefs.transform({
      inventory: ["a"],
      selected: ["a"],
      rules: [{ mode: "undefined", value: "", replacement: "", }],
    }).plan.valid,
  )
}

///|
test "compound extension and JSON boundary" {
  assert_eq(@moonsafefs.split_extension("stack.tar.gz"), ("stack.tar", ".gz"))
  assert_eq(@moonsafefs.split_extension(".gitignore"), (".gitignore", ""))
  assert_true(@moonsafefs.rules_json("[]").contains("invalid_rule_request"))
}
