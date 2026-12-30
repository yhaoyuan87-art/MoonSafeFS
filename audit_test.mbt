///|
test "identity provenance distinguishes swap from no-op" {
  let req : @moonsafefs.Request = {
    inventory: ["a", "b", "keep"],
    renames: [{ from: "a", to: "b", }, { from: "b", to: "a", }],
  }
  let p = @moonsafefs.plan(req)
  let result = @moonsafefs.audit_prefix(req, p, p.steps.length())
  assert_true(result.ok)
  assert_true(result.identities.contains({ name: "a", original: "b", }))
  assert_true(result.identities.contains({ name: "b", original: "a", }))
  assert_true(result.identities.contains({ name: "keep", original: "keep", }))
}

///|
test "tampered plans are never accepted as truthful audit" {
  let req : @moonsafefs.Request = {
    inventory: ["a", "b"],
    renames: [{ from: "a", to: "x", }],
  }
  let p = @moonsafefs.plan(req)
  let altered : @moonsafefs.Plan = {
    valid: true,
    steps: [{ phase: "commit", from: "b", to: "x", }],
    diagnostics: [],
  }
  assert_true(@moonsafefs.audit_prefix(req, p, 1).ok)
  assert_false(@moonsafefs.audit_prefix(req, altered, 1).ok)
  assert_false(@moonsafefs.audit_prefix(req, p, -1).ok)
}
