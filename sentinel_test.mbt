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
