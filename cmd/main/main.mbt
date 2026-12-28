///|
fn main {
  let orders = @lib.demo_orders()
  let anomalies = @lib.detect(orders)
  println("ERP work-order anomaly report (synthetic demo data)")
  println("orders scanned: \{orders.length()}, anomalies: \{anomalies.length()} (high: \{@lib.count_level(anomalies, "high")}, medium: \{@lib.count_level(anomalies, "medium")})")
  for anomaly in anomalies {
    println("[\{anomaly.level}] \{anomaly.order_id} \{anomaly.rule}: \{anomaly.message}")
  }
}
