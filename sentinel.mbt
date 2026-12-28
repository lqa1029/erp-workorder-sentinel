///|
/// A single ERP work order, reduced to the fields the rules need.
/// All demo data is synthetic; no real enterprise data is used.
pub(all) struct WorkOrder {
  id : String
  status : String // "pending" | "in_progress" | "done"
  due_in_days : Int // negative means overdue
  owner : String // empty means unassigned
  quantity : Int
  qc_records : Int
}

///|
/// One detected anomaly. level: "high" | "medium".
pub(all) struct Anomaly {
  order_id : String
  level : String
  rule : String
  message : String
}

///|
/// Run all anomaly rules over a list of work orders.
pub fn detect(orders : Array[WorkOrder]) -> Array[Anomaly] {
  let result : Array[Anomaly] = []
  for order in orders {
    // Rule 1: overdue and not finished.
    if order.due_in_days < 0 && order.status != "done" {
      result.push({
        order_id: order.id,
        level: "high",
        rule: "overdue",
        message: "overdue by \{-order.due_in_days} day(s), status=\{order.status}",
      })
    }
    // Rule 2: due within 3 days but nobody owns it.
    if order.due_in_days >= 0 && order.due_in_days <= 3 && order.owner == "" && order.status != "done" {
      result.push({
        order_id: order.id,
        level: "high",
        rule: "due_soon_unassigned",
        message: "due in \{order.due_in_days} day(s) with no owner",
      })
    }
    // Rule 3: finished without any QC record.
    if order.status == "done" && order.qc_records == 0 {
      result.push({
        order_id: order.id,
        level: "medium",
        rule: "done_without_qc",
        message: "marked done but has no QC record",
      })
    }
    // Rule 4: non-positive quantity.
    if order.quantity <= 0 {
      result.push({
        order_id: order.id,
        level: "high",
        rule: "invalid_quantity",
        message: "quantity is \{order.quantity}",
      })
    }
    // Rule 5: more QC records than items.
    if order.qc_records > order.quantity && order.quantity > 0 {
      result.push({
        order_id: order.id,
        level: "medium",
        rule: "qc_exceeds_quantity",
        message: "qc_records=\{order.qc_records} exceeds quantity=\{order.quantity}",
      })
    }
    // Rule 6: in progress but unassigned.
    if order.status == "in_progress" && order.owner == "" {
      result.push({
        order_id: order.id,
        level: "medium",
        rule: "in_progress_unassigned",
        message: "in progress with no owner",
      })
    }
  }
  result
}

///|
/// Count anomalies of one level ("high" or "medium").
pub fn count_level(anomalies : Array[Anomaly], level : String) -> Int {
  let mut count = 0
  for anomaly in anomalies {
    if anomaly.level == level {
      count = count + 1
    }
  }
  count
}

///|
/// Synthetic demo orders. Not real data.
pub fn demo_orders() -> Array[WorkOrder] {
  [
    { id: "WO-DEMO-001", status: "pending", due_in_days: -2, owner: "", quantity: 100, qc_records: 0 },
    { id: "WO-DEMO-002", status: "in_progress", due_in_days: 2, owner: "alice", quantity: 50, qc_records: 10 },
    { id: "WO-DEMO-003", status: "done", due_in_days: -1, owner: "bob", quantity: 20, qc_records: 0 },
    { id: "WO-DEMO-004", status: "pending", due_in_days: 10, owner: "", quantity: 0, qc_records: 0 },
    { id: "WO-DEMO-005", status: "done", due_in_days: 5, owner: "carol", quantity: 10, qc_records: 12 },
    { id: "WO-DEMO-006", status: "in_progress", due_in_days: 7, owner: "", quantity: 30, qc_records: 3 },
  ]
}

///|
/// Parse CSV text (header row skipped) into work orders.
/// Columns: id,status,due_in_days,owner,quantity,qc_records
/// Malformed rows are skipped.
pub fn parse_csv(text : String) -> Array[WorkOrder] {
  let orders : Array[WorkOrder] = []
  let lines = text.split("\n")
  for i, line in lines {
    if i == 0 { continue }
    let row = line.trim().to_owned()
    if row == "" { continue }
    let cols = row.split(",")
    if cols.length() < 6 { continue }
    orders.push({
      id: cols[0].trim().to_owned(),
      status: cols[1].trim().to_owned(),
      due_in_days: parse_int(cols[2]),
      owner: cols[3].trim().to_owned(),
      quantity: parse_int(cols[4]),
      qc_records: parse_int(cols[5]),
    })
  }
  orders
}

///|
fn parse_int(s : String) -> Int {
  match Int::from_string(s.trim().to_owned()) {
    Some(n) => n
    None => 0
  }
}
