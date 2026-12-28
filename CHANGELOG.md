# Changelog

## v0.2.0
- CSV 解析 `parse_csv`（跳过表头与坏行）
- 临期阈值可配置 `detect_with_config`
- 文本报告 `format_report`、JSON 输出 `anomalies_to_json`
- 新增规则：unknown_status、negative_qc（共 8 条）
- 严重度排序、级别过滤、按规则计数、受影响工单列表
- 健康分 `health_score`（high -10 / medium -4）
- 边界示例 examples/edge-cases.csv，测试扩至 11 个

## v0.1.0
- 6 条异常规则与合成演示数据，CLI 文本报告
