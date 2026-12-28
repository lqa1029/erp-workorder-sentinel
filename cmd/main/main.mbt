///|
fn main {
  let orders = @lib.demo_orders()
  println(@lib.format_report(orders, @lib.detect(orders)))
}
