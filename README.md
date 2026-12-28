# erp-workorder-sentinel

ERP 工单异常检测 CLI，用 MoonBit 实现。制造企业 ERP 里工单逾期未产、无人负责、完工无质检、数量异常等问题靠人工巡查容易漏；本工具用规则引擎自动扫描工单，输出分级异常报告，可接入定时任务每日巡检。

全部演示数据为脱敏合成数据（`WO-DEMO-xxx`），不含任何真实企业、客户或订单信息，不连接真实 ERP 系统。

## 检测规则

| 规则 | 级别 | 条件 |
| --- | --- | --- |
| overdue | high | 已逾期（due_in_days < 0）且未完工 |
| due_soon_unassigned | high | 3 天内到期、无负责人、未完工 |
| invalid_quantity | high | 工单数量 ≤ 0 |
| done_without_qc | medium | 已完工但无质检记录 |
| qc_exceeds_quantity | medium | 质检记录数超过工单数量 |
| in_progress_unassigned | medium | 生产中但无负责人 |
| unknown_status | medium | 状态值不在 pending/in_progress/done 内 |
| negative_qc | high | 质检记录数为负 |

## 运行

需要 MoonBit CLI（https://www.moonbitlang.com/download/）：

```bash
moon run cmd/main
```

预期输出（合成演示数据）：

```text
ERP work-order anomaly report (synthetic demo data)
orders scanned: 6, anomalies: 5 (high: 2, medium: 3)
[high] WO-DEMO-001 overdue: overdue by 2 day(s), status=pending
[medium] WO-DEMO-003 done_without_qc: marked done but has no QC record
[high] WO-DEMO-004 invalid_quantity: quantity is 0
[medium] WO-DEMO-005 qc_exceeds_quantity: qc_records=12 exceeds quantity=10
[medium] WO-DEMO-006 in_progress_unassigned: in progress with no owner
```

示例数据见 `examples/demo-orders.csv`（与内置演示数据一致）。

## 测试

```bash
moon test
```

## 库 API

- `parse_csv(text)`：解析 CSV 工单（列 id,status,due_in_days,owner,quantity,qc_records）
- `detect(orders)` / `detect_with_config(orders, { due_soon_days: 7 })`：异常检测
- `format_report(orders, anomalies)`：文本报告；`anomalies_to_json(anomalies)`：JSON 输出
- `sort_by_severity` / `filter_level` / `count_rule` / `affected_orders` / `health_score`

示例数据：`examples/demo-orders.csv`、`examples/edge-cases.csv`（均为合成数据）。

## 路线图

- CLI 读取 CSV 文件路径与退出码（供 CI / 定时任务调用）
- 规则开关与阈值配置文件

## 许可证

Apache-2.0。原创项目；规则草案由 AI 辅助生成后人工筛选，技术选择与质量由作者掌握。
