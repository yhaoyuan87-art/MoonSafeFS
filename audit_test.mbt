///|
test "identity provenance distinguishes swap from no-op" {
  let req : @core.Request = {
    inventory: ["a", "b", "keep"],
    renames: [{ from: "a", to: "b", }, { from: "b", to: "a", }],
  }
  let p = @core.plan(req)
  let result = @core.audit_prefix(req, p, p.steps.length())
  assert_true(result.ok)
  assert_true(result.identities.contains({ name: "a", original: "b", }))
  assert_true(result.identities.contains({ name: "b", original: "a", }))
  assert_true(result.identities.contains({ name: "keep", original: "keep", }))
}

///|
test "tampered plans are never accepted as truthful audit" {
  let req : @core.Request = {
    inventory: ["a", "b"],
    renames: [{ from: "a", to: "x", }],
  }
  let p = @core.plan(req)
  let altered : @core.Plan = {
    valid: true,
    steps: [{ phase: "commit", from: "b", to: "x", }],
    diagnostics: [],
  }
  assert_true(@core.audit_prefix(req, p, 1).ok)
  assert_false(@core.audit_prefix(req, altered, 1).ok)
  assert_false(@core.audit_prefix(req, p, -1).ok)
}
