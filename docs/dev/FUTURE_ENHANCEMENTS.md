# Future Enhancements

## Time Series Panels to Consider

The following metrics are kept in VictoriaMetrics for potential future time series panels:

| Metric | Current Panel | Future Panel Idea |
|--------|---------------|-------------------|
| `xrpl_ledger_age_seconds` | Ledger Age (stat) | "Ledger Age Over Time" - could reveal network congestion patterns |
| `xrpl_proposers` | Proposers (stat) | "Proposers Over Time" - network health trends, validator participation |
| `xrpl_validation_quorum` | Quorum (stat) | "Quorum Over Time" - track quorum changes, network stability |

### Why These Matter
- **Ledger Age**: Spikes indicate network slowdowns or congestion events
- **Proposers**: Drops could indicate validator outages or network partitions  
- **Quorum**: Changes reflect UNL modifications or validator availability

### Implementation Notes
- These metrics are already flowing to VictoriaMetrics via the collector
- Stat panels were switched to state-exporter for real-time display (1-2s updates)
- Time series panels would use VictoriaMetrics datasource (`uid: victoria`)

---

*Added: 2025-11-30*
*Context: State-exporter migration for real-time stat panels*
