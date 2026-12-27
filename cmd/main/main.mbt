///|
fn main {
  println(
    @core.plan_json(
      "{\"inventory\":[\"a.txt\",\"b.txt\"],\"renames\":[{\"from\":\"a.txt\",\"to\":\"b.txt\"},{\"from\":\"b.txt\",\"to\":\"a.txt\"}]}",
    ),
  )
}
