///|
test "demo data triggers expected anomalies" {
  let anomalies = detect(demo_orders())
  // WO-DEMO-001: overdue + due_soon? no (overdue) -> overdue only... plus
  // unassigned but pending, so exactly 1 for 001.
  // 002: clean. 003: done_without_qc. 004: invalid_quantity.
  // 005: qc_exceeds_quantity. 006: in_progress_unassigned.
  inspect(anomalies.length(), content="5")
  inspect(count_level(anomalies, "high"), content="2")
  inspect(count_level(anomalies, "medium"), content="3")
}

///|
test "clean orders produce no anomalies" {
  let orders : Array[WorkOrder] = [
    { id: "WO-OK-1", status: "in_progress", due_in_days: 5, owner: "alice", quantity: 10, qc_records: 2 },
    { id: "WO-OK-2", status: "done", due_in_days: -1, owner: "bob", quantity: 10, qc_records: 10 },
  ]
  inspect(detect(orders).length(), content="0")
}

///|
test "parse_csv reads demo rows and skips malformed" {
  let csv = "id,status,due_in_days,owner,quantity,qc_records\nWO-1,pending,-2,,100,0\nbad,row\nWO-2,done,5,bob,10,10\n"
  let orders = parse_csv(csv)
  inspect(orders.length(), content="2")
  inspect(orders[0].due_in_days, content="-2")
  inspect(detect(orders).length(), content="1")
}

///|
test "config widens due-soon window" {
  let orders : Array[WorkOrder] = [
    { id: "WO-C1", status: "pending", due_in_days: 5, owner: "", quantity: 10, qc_records: 0 },
  ]
  inspect(detect(orders).length(), content="0")
  inspect(detect_with_config(orders, { due_soon_days: 7 }).length(), content="1")
}

///|
test "format_report includes summary and lines" {
  let orders = demo_orders()
  let report = format_report(orders, detect(orders))
  inspect(report.contains("orders scanned: 6"), content="true")
  inspect(report.contains("WO-DEMO-001"), content="true")
}

///|
test "anomalies_to_json produces array" {
  let json = anomalies_to_json(detect(demo_orders()))
  inspect(json.contains("\"rule\":\"overdue\""), content="true")
  inspect(anomalies_to_json([]), content="[]")
}

///|
test "unknown status and negative qc are flagged" {
  let orders : Array[WorkOrder] = [
    { id: "WO-X1", status: "weird", due_in_days: 9, owner: "a", quantity: 5, qc_records: -1 },
  ]
  inspect(detect(orders).length(), content="2")
}

///|
test "sort puts high first and filter works" {
  let sorted = sort_by_severity(detect(demo_orders()))
  inspect(sorted[0].level, content="high")
  inspect(filter_level(sorted, "medium").length(), content="3")
}

///|
test "rule counts and affected orders" {
  let anomalies = detect(demo_orders())
  inspect(count_rule(anomalies, "overdue"), content="1")
  inspect(affected_orders(anomalies).length(), content="5")
}

///|
test "health score penalizes by severity" {
  let orders = demo_orders()
  inspect(health_score(orders, detect(orders)), content="68")
  inspect(health_score([], []), content="100")
}

///|
test "edge cases: due today unassigned, clean done, long overdue" {
  let csv = "id,status,due_in_days,owner,quantity,qc_records\nWO-E1,pending,0,,1,0\nWO-E2,done,0,alice,1,1\nWO-E3,in_progress,-30,bob,1000,999\n"
  let anomalies = detect(parse_csv(csv))
  inspect(count_rule(anomalies, "due_soon_unassigned"), content="1")
  inspect(count_rule(anomalies, "overdue"), content="1")
  inspect(affected_orders(anomalies).length(), content="2")
}
