///|
#export_name("plan_json")
pub fn plan_json(input : String) -> String {
  @core.plan_json(input)
}

///|
#export_name("rules_json")
pub fn rules_json(input : String) -> String {
  @core.rules_json(input)
}

///|
#export_name("audit_json")
pub fn audit_json(input : String) -> String {
  @core.audit_json(input)
}
