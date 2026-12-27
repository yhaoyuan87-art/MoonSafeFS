///|
/// A transformation applies to the stem, preserving the last extension.
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct NameRule {
  mode : String
  value : String
  replacement : String
}

///|
/// Caller explicitly selects filenames. Rules run in given order.
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct RuleRequest {
  inventory : Array[String]
  selected : Array[String]
  rules : Array[NameRule]
}

///|
#derive(Eq, Debug, @json.ToJson, @json.FromJson)
pub(all) struct RuleResult {
  renames : Array[Rename]
  plan : Plan
}

///|
/// Keep dotfiles intact and preserve compound suffix's final extension.
pub fn split_extension(name : String) -> (String, String) {
  match name.rev_split_once(".") {
    Some((head, tail)) =>
      if head.length() > 0 {
        (head.to_owned(), "." + tail.to_owned())
      } else {
        (name, "")
      }
    None => (name, "")
  }
}

///|
/// Transform every selected name with an explicit rule sequence, then run
/// the same transaction validator used for hand-authored renames.
pub fn transform(req : RuleRequest) -> RuleResult {
  let errors : Array[Diagnostic] = []
  for rule in req.rules {
    if !["prefix", "suffix", "replace", "lowercase", "uppercase"].contains(
        rule.mode,
      ) {
      errors.push({ code: "unknown_rule", name: rule.mode, })
    } else if rule.mode == "replace" && rule.value == "" {
      errors.push({ code: "empty_replace_pattern", name: "", })
    }
  }
  if errors.length() > 0 {
    return {
      renames: [],
      plan: { valid: false, steps: [], diagnostics: errors, },
    }
  }
  let renames : Array[Rename] = []
  for name in req.selected {
    let (stem, ext) = split_extension(name)
    let mut out = stem
    for rule in req.rules {
      match rule.mode {
        "prefix" => out = rule.value + out
        "suffix" => out = out + rule.value
        "replace" => out = out.replace_all(old=rule.value, new=rule.replacement)
        "lowercase" => out = out.to_lower()
        "uppercase" => out = out.to_upper()
        _ => ()
      }
    }
    renames.push({ from: name, to: out + ext, })
  }
  { renames, plan: plan({ inventory: req.inventory, renames, }), }
}

///|
pub fn rules_json(input : String) -> String {
  let result = try {
    let req : RuleRequest = @json.from_json(
      @json.parse(input, reject_duplicate_keys=true),
    )
    transform(req)
  } catch {
    _ =>
      {
        renames: [],
        plan: {
          valid: false,
          steps: [],
          diagnostics: [{ code: "invalid_rule_request", name: "", }],
        },
      }
  }
  @json.to_json(result).stringify()
}
