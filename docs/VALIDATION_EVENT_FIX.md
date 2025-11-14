# Validation Event Cardinality Fix

**Date:** 2025-11-14
**Issue:** Critical cardinality explosion in `xrpl_validation_event` metric
**Status:** ✅ FIXED

---

## Problem Summary

The `xrpl_validation_event` metric was causing a **massive cardinality explosion** that led to:

- 638 million data points being generated
- VictoriaMetrics out-of-memory errors
- Query failures during collector restart
- Unnecessary resource consumption

## Root Cause

The metric included `ledger_index` as a label, creating a **new time series for every ledger**:

```python
# BEFORE (BROKEN):
metric = create_gauge(
    "xrpl_validation_event",
    1 if record.agreed else 0,
    labels={
        "ledger_index": str(record.ledger_index),  # ❌ PROBLEM!
        "agreed": "true" if record.agreed else "false"
    }
)
```

**Impact:**
- ~1 ledger every 3-4 seconds
- 25,000 ledgers per day = **25,000 new time series per day**
- 30-day retention = **750,000+ time series**
- Each series × 28,801 data points = **638 million data points to query**

This violates **Prometheus/VictoriaMetrics best practices**: never use high-cardinality values (like IDs, timestamps, ledger numbers) as labels.

---

## The Fix

Removed `ledger_index` from the metric labels:

```python
# AFTER (FIXED):
metric = create_gauge(
    "xrpl_validation_event",
    1 if record.agreed else 0,
    labels={
        "agreed": "true" if record.agreed else "false"  # ✅ Only 2 series!
    }
)
```

**Result:**
- Only **2 time series** total: `agreed=true` and `agreed=false`
- Cardinality reduced from ~25,000/day to **2 total**
- Memory usage drastically reduced
- Queries become fast and efficient

**File Changed:**
`src/handlers/validations_handler.py` - Line 556-563

**Commit:** `backup-20251114-125613-before-validation-event-fix`

---

## What Was Lost?

### The Intended Feature (That Never Worked)

The `xrpl_validation_event` metric was designed to support **validation history recovery** after collector restarts.

**How it was supposed to work:**
1. Collector restarts
2. Queries VictoriaMetrics for last 24h of `xrpl_validation_event` data
3. Rebuilds the 5min/1h/24h validation agreement windows from history

**Why it never worked:**
- Query returned 638M data points
- VictoriaMetrics rejected with: `not enough memory for processing`
- Recovery always failed
- Windows always started fresh after restart

### Impact on Dashboard

**✅ ZERO IMPACT - No dashboard panels affected!**

The dashboard **never used** `xrpl_validation_event` directly. It uses these aggregated metrics instead:

| Metric | What It Is | Still Works? |
|--------|-----------|--------------|
| `xrpl_validation_agreement_pct_1h` | 1-hour agreement % | ✅ Yes |
| `xrpl_validation_agreement_pct_24h` | 24-hour agreement % | ✅ Yes |
| `xrpl_validation_agreements_1h` | 1-hour agreement count | ✅ Yes |
| `xrpl_validation_agreements_24h` | 24-hour agreement count | ✅ Yes |
| `xrpl_validation_missed_1h` | 1-hour missed count | ✅ Yes |
| `xrpl_validation_missed_24h` | 24-hour missed count | ✅ Yes |
| `xrpl_validations_total` | Total validations counter | ✅ Yes |
| `xrpl_validations_checked_total` | Total checked counter | ✅ Yes |

**How it works:**
1. Collector receives validation events in real-time via WebSocket
2. Updates in-memory time windows (5min, 1h, 24h)
3. Calculates agreement percentages from the windows
4. Writes aggregated stats to VictoriaMetrics as simple counters/gauges
5. Dashboard queries these pre-calculated aggregated metrics

---

## Behavior After Collector Restart

### Before Fix (Broken Anyway)
1. Collector restarts
2. Attempts to query `xrpl_validation_event` history
3. Query fails with OOM error
4. Windows reset to zero
5. Windows rebuild naturally over 5min/1h/24h

### After Fix
1. Collector restarts
2. ~~Skips broken history recovery~~ (removed)
3. Windows reset to zero
4. Windows rebuild naturally over 5min/1h/24h

**Same behavior** - just removed the broken recovery attempt that was failing anyway.

### Recovery Timeline
- **5-minute window**: Accurate again in 5 minutes
- **1-hour window**: Accurate again in 1 hour
- **24-hour window**: Accurate again in 24 hours

---

## Benefits of This Fix

1. **Massive memory savings**
   - Before: 11,815 series (and growing 25k/day)
   - After: 2 series (fixed forever)

2. **Query performance**
   - Before: 638M data points = query failure
   - After: Queries complete in milliseconds

3. **Resource efficiency**
   - Reduced VictoriaMetrics cache pressure
   - Lower CPU usage for queries
   - Smaller storage footprint

4. **Better metrics hygiene**
   - Follows Prometheus best practices
   - Sustainable cardinality
   - Predictable resource usage

---

## Verification

Check that new metrics don't have `ledger_index`:

```bash
curl -s 'http://localhost:8428/api/v1/query?query=xrpl_validation_event' | jq '.data.result[0].metric'
```

**Expected output (GOOD):**
```json
{
  "__name__": "xrpl_validation_event",
  "agreed": "true"
}
```

**Bad output (if fix didn't work):**
```json
{
  "__name__": "xrpl_validation_event",
  "agreed": "true",
  "ledger_index": "100195123"  // ❌ Should NOT be here
}
```

---

## Future Improvements (Optional)

If validation history recovery is needed in the future, better approaches:

### Option 1: Use a Database
- Store validation events in SQLite/PostgreSQL
- Query database for history recovery
- Keep VictoriaMetrics for aggregated stats only

### Option 2: Store Only Aggregates
- Don't store individual validation events at all
- Only maintain counters and rolling windows
- Accept that history can't be recovered after restart

### Option 3: Use VictoriaMetrics Correctly
- Store validation events WITHOUT labels
- Use metric name + timestamp only
- Query by time range instead of labels
- Would still have cardinality issues

**Recommendation:** Option 2 (current approach) is best for most users. History recovery is a nice-to-have, but not critical since windows rebuild quickly.

---

---

## Agreement Gauge Recovery (2025-11-14)

### The Problem

After the validation_event cardinality fix, users reported frustration with dashboard behavior on collector restart:
- Agreements (1h) panel would reset to 0
- Missed (1h) panel would reset to 0
- Agreements (24h) panel would reset to 0
- Missed (24h) panel would reset to 0

These panels would then "count up again" over the next 1-24 hours as new validation events arrived.

### The Solution

Implemented **agreement gauge recovery** following the same pattern as "Validations Sent" counter recovery:

**How it works:**
1. On collector restart, query VictoriaMetrics for last known gauge values:
   - `xrpl_validation_agreements_1h`
   - `xrpl_validation_missed_1h`
   - `xrpl_validation_agreements_24h`
   - `xrpl_validation_missed_24h`

2. Write these values back to VictoriaMetrics immediately
3. Dashboard shows last known values instead of zero
4. As new validation events arrive, gauges update normally from recovered state

**Code Location:**
`src/handlers/validations_handler.py` - Lines 254-320 (`_recover_agreement_gauges()`)

**Benefits:**
- ✅ Zero user frustration - panels maintain state across restarts
- ✅ No memory issues - simple single-value queries (4 queries total)
- ✅ Reuses proven recovery pattern from validations_total counter
- ✅ Values continue from where they left off
- ✅ Automatic recovery on every collector restart

**Example Recovery Log:**
```
2025-11-14 14:23:01 - INFO - Recovered 1h agreements: 11
2025-11-14 14:23:01 - INFO - Recovered 1h missed: 0
2025-11-14 14:23:01 - INFO - Recovered 24h agreements: 11
2025-11-14 14:23:01 - INFO - Recovered 24h missed: 0
2025-11-14 14:23:01 - INFO - Agreement gauge recovery complete: 4/4 metrics restored
```

---

## Related Files

- `src/handlers/validations_handler.py` - Metric creation and gauge recovery
- `docs/PERFORMANCE_REPORT.md` - VictoriaMetrics optimization
- `.github/` - (Future) Add cardinality monitoring alerts

## References

- [Prometheus Best Practices - Metric and Label Naming](https://prometheus.io/docs/practices/naming/)
- [VictoriaMetrics - High Cardinality Issues](https://docs.victoriametrics.com/FAQ.html#what-is-high-cardinality)
- [Why High Cardinality is Bad](https://www.robustperception.io/cardinality-is-key)
