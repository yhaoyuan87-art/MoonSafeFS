///|
/// A filename-only rename operation, relative to one user-selected root.
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct Rename {
  from : String
  to : String
}

///|
/// Inventory is the complete listing of a single directory; names include
/// files, directories and links, since any of them can occupy a destination.
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct Request {
  inventory : Array[String]
  renames : Array[Rename]
}

///|
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct Diagnostic {
  code : String
  name : String
}

///|
/// Every physical action is from an existing name to a vacant name.
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct Step {
  phase : String
  from : String
  to : String
}

///|
/// A plan is deterministic, and invalid plans never contain executable steps.
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct Plan {
  valid : Bool
  steps : Array[Step]
  diagnostics : Array[Diagnostic]
}

///|
/// Portable name comparison errs on the side of rejecting case aliases.
pub fn key(name : String) -> String {
  name.to_lower()
}

///|
/// Validate a single portable basename. Reject paths, control characters,
/// device names, reserved journal names and Windows-invalid suffixes.
pub fn validate_name(name : String) -> String? {
  if name == "" || name == "." || name == ".." {
    return Some("empty_or_dot")
  }
  // Common Linux filesystems limit a single component by UTF-8 bytes.
  let mut bytes = 0
  for c in name {
    let n = c.to_int()
    bytes += if n < 0x80 {
      1
    } else if n < 0x800 {
      2
    } else if n < 0x10000 {
      3
    } else {
      4
    }
  }
  if name.length() > 240 || bytes > 240 {
    return Some("name_too_long")
  }
  if name.has_suffix(".") || name.has_suffix(" ") {
    return Some("invalid_suffix")
  }
  for c in name {
    if c.is_control() ||
      c == '\u202d' ||
      c == '\u202e' ||
      (c.to_int() >= 0x2066 && c.to_int() <= 0x2069) ||
      c == '/' ||
      c == '\\' ||
      c == ':' ||
      c == '*' ||
      c == '?' ||
      c == '"' ||
      c == '<' ||
      c == '>' ||
      c == '|' {
      return Some("invalid_char")
    }
  }
  let lower = key(name)
  if lower.has_prefix(".moonsafefs-") {
    return Some("reserved_internal")
  }
  let base = match lower.split_once(".") {
    Some((head, _)) => head.trim_end(chars=" ").to_owned()
    None => lower
  }
  if [
      "con", "prn", "aux", "nul", "com1", "com2", "com3", "com4", "com5", "com6",
      "com7", "com8", "com9", "lpt1", "lpt2", "lpt3", "lpt4", "lpt5", "lpt6", "lpt7",
      "lpt8", "lpt9", "com¹", "com²", "com³", "lpt¹", "lpt²", "lpt³",
    ].contains(base) {
    return Some("reserved_device")
  }
  None
}

///|
fn diag(items : Array[Diagnostic], code : String, name : String) -> Unit {
  items.push({ code, name, })
}

///|
/// Construct a two-phase schedule. Stage every actual source under a vacant
/// temporary basename before committing any target. This treats cycles, swaps,
/// and case-only changes uniformly rather than depending on input order.
pub fn plan(req : Request) -> Plan {
  let errors : Array[Diagnostic] = []
  let occupied : Map[String, String] = Map([])
  for name in req.inventory {
    let k = key(name)
    if occupied.contains(k) {
      diag(errors, "inventory_alias", name)
    } else {
      occupied.set(k, name)
    }
  }
  let sources : Map[String, String] = Map([])
  let targets : Map[String, String] = Map([])
  let active : Array[Rename] = []
  for op in req.renames {
    let sk = key(op.from)
    let tk = key(op.to)
    match validate_name(op.from) {
      Some(code) => diag(errors, "source_" + code, op.from)
      None => ()
    }
    match validate_name(op.to) {
      Some(code) => diag(errors, "target_" + code, op.to)
      None => ()
    }
    if sources.contains(sk) {
      diag(errors, "duplicate_source", op.from)
    }
    sources.set(sk, op.from)
    match occupied.get(sk) {
      None => diag(errors, "source_missing", op.from)
      Some(actual) =>
        if actual != op.from {
          diag(errors, "source_spelling_mismatch", op.from)
        }
    }
    if targets.contains(tk) {
      diag(errors, "duplicate_target", op.to)
    }
    targets.set(tk, op.to)
    if op.from != op.to {
      active.push(op)
    }
  }
  for op in active {
    let tk = key(op.to)
    if occupied.contains(tk) && !sources.contains(tk) {
      diag(errors, "target_occupied", op.to)
    }
  }
  if errors.length() > 0 {
    return { valid: false, steps: [], diagnostics: errors, }
  }
  let staged : Array[Step] = []
  let commits : Array[Step] = []
  let mut serial = 0
  for op in active {
    let mut tmp = ".moonsafefs-stage-\{serial}"
    while occupied.contains(key(tmp)) || targets.contains(key(tmp)) {
      serial += 1
      tmp = ".moonsafefs-stage-\{serial}"
    }
    occupied.set(key(tmp), tmp)
    serial += 1
    staged.push({ phase: "stage", from: op.from, to: tmp, })
    commits.push({ phase: "commit", from: tmp, to: op.to, })
  }
  { valid: true, steps: staged + commits, diagnostics: [], }
}

///|
/// Return inverse steps for a verified completed prefix. The host must
/// authenticate each file identity and check vacancies before applying them.
pub fn rollback_prefix(p : Plan, completed : Int32) -> Array[Step]? {
  if !p.valid || completed < 0 || completed > p.steps.length() {
    return None
  }
  let out : Array[Step] = []
  for i = completed - 1; i >= 0; i = i - 1 {
    let s = p.steps[i]
    out.push({ phase: "rollback", from: s.to, to: s.from, })
  }
  Some(out)
}

///|
/// Execute a schedule over an inventory model for tests and previews.
/// No filesystem calls: every precondition is verified in the model.
pub fn simulate(
  inventory : Array[String],
  steps : Array[Step],
) -> Array[String]? {
  let state : Map[String, String] = Map([])
  for name in inventory {
    if state.contains(key(name)) {
      return None
    }
    state.set(key(name), name)
  }
  for s in steps {
    let a = key(s.from)
    let b = key(s.to)
    match state.get(a) {
      Some(name) => if name != s.from { return None }
      None => return None
    }
    if state.contains(b) {
      return None
    }
    state.remove(a)
    state.set(b, s.to)
  }
  let result : Array[String] = []
  for _, name in state {
    result.push(name)
  }
  result.sort_by(fn(a, b) {
    let aa = a.to_array()
    let bb = b.to_array()
    let mut i = 0
    while i < aa.length() && i < bb.length() {
      if aa[i] < bb[i] {
        return -1
      }
      if aa[i] > bb[i] {
        return 1
      }
      i += 1
    }
    aa.length() - bb.length()
  })
  Some(result)
}

///|
/// JSON boundary for JavaScript, CLI and browser clients.
pub fn plan_json(input : String) -> String {
  let result = try {
    let raw = @json.parse(input, reject_duplicate_keys=true)
    let req : Request = @json.from_json(raw)
    plan(req)
  } catch {
    _ =>
      {
        valid: false,
        steps: [],
        diagnostics: [{ code: "invalid_json_request", name: "", }],
      }
  }
  @json.to_json(result).stringify()
}
