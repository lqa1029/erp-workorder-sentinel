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
pub(all) struct Config {
  due_soon_days : Int
}

pub fn default_config() -> Config {
  { due_soon_days: 3 }
}

pub fn detect(orders : Array[WorkOrder]) -> Array[Anomaly] {
  detect_with_config(orders, default_config())
}

pub fn detect_with_config(orders : Array[WorkOrder], config : Config) -> Array[Anomaly] {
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
    if order.due_in_days >= 0 && order.due_in_days <= config.due_soon_days && order.owner == "" && order.status != "done" {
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
    // Rule 7: unknown status value (data quality).
    if order.status != "pending" && order.status != "in_progress" && order.status != "done" {
      result.push({
        order_id: order.id,
        level: "medium",
        rule: "unknown_status",
        message: "status=\{order.status} is not a known value",
      })
    }
    // Rule 8: negative QC record count.
    if order.qc_records < 0 {
      result.push({
        order_id: order.id,
        level: "high",
        rule: "negative_qc",
        message: "qc_records is \{order.qc_records}",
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
  let lines : Array[String] = text.split("\n").map(fn(v) { v.to_owned() }).collect()
  for i, line in lines {
    if i == 0 { continue }
    let row = line.trim().to_owned()
    if row == "" { continue }
    let cols : Array[String] = row.split(",").map(fn(v) { v.to_owned() }).collect()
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
  let t = s.trim().to_owned()
  let mut sign = 1
  let mut value = 0
  for i, c in t {
    if i == 0 && c == '-' {
      sign = -1
    } else if c >= '0' && c <= '9' {
      value = value * 10 + (c.to_int() - '0'.to_int())
    }
  }
  sign * value
}

///|
/// Render anomalies as a plain-text report, one line per anomaly.
pub fn format_report(orders : Array[WorkOrder], anomalies : Array[Anomaly]) -> String {
  let mut out = "ERP work-order anomaly report (synthetic demo data)\n"
  out = out + "orders scanned: \{orders.length()}, anomalies: \{anomalies.length()} (high: \{count_level(anomalies, "high")}, medium: \{count_level(anomalies, "medium")})"
  for anomaly in anomalies {
    out = out + "\n[\{anomaly.level}] \{anomaly.order_id} \{anomaly.rule}: \{anomaly.message}"
  }
  out
}

///|
fn json_escape(s : String) -> String {
  let mut out = ""
  for c in s {
    if c == '"' {
      out = out + "\\\""
    } else if c == '\\' {
      out = out + "\\\\"
    } else {
      out = out + c.to_string()
    }
  }
  out
}

///|
/// Render anomalies as a JSON array for CI / scheduled jobs.
pub fn anomalies_to_json(anomalies : Array[Anomaly]) -> String {
  let mut out = "["
  for i, a in anomalies {
    if i > 0 { out = out + "," }
    out = out + "{\"order_id\":\"" + json_escape(a.order_id) + "\",\"level\":\"" + a.level + "\",\"rule\":\"" + a.rule + "\",\"message\":\"" + json_escape(a.message) + "\"}"
  }
  out + "]"
}

///|
/// High-severity anomalies first, stable within each level.
pub fn sort_by_severity(anomalies : Array[Anomaly]) -> Array[Anomaly] {
  let result : Array[Anomaly] = []
  for a in anomalies {
    if a.level == "high" { result.push(a) }
  }
  for a in anomalies {
    if a.level != "high" { result.push(a) }
  }
  result
}

///|
/// Keep only anomalies of one level.
pub fn filter_level(anomalies : Array[Anomaly], level : String) -> Array[Anomaly] {
  let result : Array[Anomaly] = []
  for a in anomalies {
    if a.level == level { result.push(a) }
  }
  result
}

///|
/// Count anomalies triggered by one rule name.
pub fn count_rule(anomalies : Array[Anomaly], rule : String) -> Int {
  let mut count = 0
  for a in anomalies {
    if a.rule == rule { count = count + 1 }
  }
  count
}

///|
/// Distinct order ids that have at least one anomaly.
pub fn affected_orders(anomalies : Array[Anomaly]) -> Array[String] {
  let result : Array[String] = []
  for a in anomalies {
    let mut seen = false
    for id in result {
      if id == a.order_id { seen = true }
    }
    if !seen { result.push(a.order_id) }
  }
  result
}

///|
/// Simple health score 0-100: high anomalies cost 10, medium cost 4.
pub fn health_score(orders : Array[WorkOrder], anomalies : Array[Anomaly]) -> Int {
  if orders.length() == 0 { return 100 }
  let penalty = count_level(anomalies, "high") * 10 + count_level(anomalies, "medium") * 4
  let score = 100 - penalty
  if score < 0 { 0 } else { score }
}
