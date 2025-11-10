# V3 Planning & Research Documentation

This directory contains the planning, research, and validation work that preceded the v3.0 (XRPL Sentinel) development.

## Contents

### Architecture Analysis
- **V3_REWRITE_ANALYSIS.md** - Complete analysis of why v3.0 requires a full rewrite
- **V3_ENHANCEMENTS_REVISED.md** - Technology comparison and enhancement proposals
- **WEBSOCKET_VS_HTTP_ANALYSIS.md** - Detailed comparison of WebSocket vs HTTP API approaches

### Metrics Research
- **METRICS_COMPARISON_TABLE.md** - Complete breakdown of all 43 metrics by source
- **METRICS_GAP_ANALYSIS.md** - Analysis of metrics availability across different data sources

### xrpl-py Validation
- **XRPL_PY_VALIDATION_SUMMARY.md** - Summary of xrpl-py library validation
- **XRPL_PY_MODULE_ANALYSIS.md** - Detailed analysis of xrpl-py capabilities
- **VALIDATION_COMPLETE.md** - Final validation results confirming 100% metric coverage
- **XRPL_API_COMPLETE_REFERENCE.md** - Complete reference of XRPL API endpoints

### Historical
- **V3_PLANNING_PROJECT.md** - Original PROJECT.md from the v3 planning phase

## Validation Tests

See `tests/research/` for the xrpl-py validation test scripts:
- `test_xrpl_py.py` - Basic xrpl-py functionality tests
- `test_subscribe_model.py` - WebSocket subscription validation
- `test_request_methods.py` - HTTP request method validation
- `test_v3_requests.py` - v3 specific request validation

## Origin

These files were created during the v3 planning phase in:
`/home/grapedrop/projects/xrpl-validator-dashboard-v3/`

This planning work validated the architecture decisions and confirmed that xrpl-py could provide all 43 metrics needed for v3.0.

## Key Findings

1. **xrpl-py is viable** - 100% of v2.0 metrics can be collected via xrpl-py
2. **Hybrid approach needed** - WebSocket (51-63% of metrics) + HTTP (37-49%)
3. **Complete rewrite justified** - Clean architecture better than retrofitting v2.0
4. **VictoriaMetrics chosen** - Single database simplifies architecture
5. **92% reduction in HTTP requests** - From 42/min to 3.2/min

---

**These documents are reference only** - they informed the v3.0 implementation but are not part of the active codebase.
