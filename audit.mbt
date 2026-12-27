///|
/// A filesystem-independent identity trace. Each final name maps to the
/// original file name, not just membership in the output name set.
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct Identity {
  name : String
  original : String
}

///|
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct AuditResult {
  ok : Bool
  completed : Int32
  identities : Array[Identity]
  diagnostic : String
}

///|
fn audit_failure(completed : Int32, diagnostic : String) -> AuditResult {
  { ok: false, completed, identities: [], diagnostic, }
}

///|
/// Replay a schedule independently, retaining file provenance. For each
/// completed step, require exact source spelling and vacant destination.
pub fn audit_prefix(req : Request, p : Plan, completed : Int32) -> AuditResult {
  if !p.valid || plan(req) != p || completed < 0 || completed > p.steps.length() {
    return audit_failure(0, "invalid_plan_or_prefix")
  }
  let positions : Map[String, Identity] = Map([])
  for name in req.inventory {
    positions.set(key(name), { name, original: name, })
  }
  for i in 0..<completed {
    let step = p.steps[i]
    let a = key(step.from)
    let b = key(step.to)
    let identity = match positions.get(a) {
      Some(x) => x
      None => return audit_failure(i, "source_missing")
    }
    if identity.name != step.from || positions.contains(b) {
      return audit_failure(i, "identity_or_vacancy_failure")
    }
    positions.remove(a)
    positions.set(b, { name: step.to, original: identity.original, })
  }
  let renames : Map[String, String] = Map([])
  for r in req.renames {
    renames.set(r.from, r.to)
  }
  let identities : Array[Identity] = []
  for _, item in positions {
    identities.push(item)
  }
  identities.sort_by(fn(a, b) { a.name.compare(b.name) })
  if completed == p.steps.length() {
    for item in identities {
      let expected = match renames.get(item.original) {
        Some(target) => target
        None => item.original
      }
      if expected != item.name {
        return audit_failure(completed, "final_identity_mismatch")
      }
    }
  }
  { ok: true, completed, identities, diagnostic: "", }
}

///|
#derive(@json.FromJson)
priv struct AuditRequest {
  request : Request
  candidate : Plan
  completed : Int32
}

///|
pub fn audit_json(input : String) -> String {
  let result = try {
    let args : AuditRequest = @json.from_json(
      @json.parse(input, reject_duplicate_keys=true),
    )
    audit_prefix(args.request, args.candidate, args.completed)
  } catch {
    _ => audit_failure(0, "invalid_audit_request")
  }
  @json.to_json(result).stringify()
}
