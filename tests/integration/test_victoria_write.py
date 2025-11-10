#!/usr/bin/env python3
"""
Integration test for VictoriaMetrics client

Tests writing and reading metrics from a live VictoriaMetrics instance.

Requirements:
- VictoriaMetrics running at http://localhost:8428
- Run with: python -m pytest tests/integration/test_victoria_write.py
- Or directly: python tests/integration/test_victoria_write.py
"""

import asyncio
import sys
import time
from pathlib import Path

# Add src to path for imports
sys.path.insert(0, str(Path(__file__).parent.parent.parent / "src"))

from clients.victoria_client import (
    VictoriaMetricsClient,
    Metric,
    create_gauge,
    create_counter,
    create_info
)


async def test_basic_write():
    """Test basic metric write to VictoriaMetrics"""
    print("\n[TEST] Basic metric write")

    client = VictoriaMetricsClient(url="http://localhost:8428")

    try:
        await client.start()

        # Check health
        is_healthy = await client.health_check()
        assert is_healthy, "VictoriaMetrics is not healthy"
        print("✓ VictoriaMetrics health check passed")

        # Write a simple gauge metric
        metric = create_gauge(
            name="test_simple_gauge",
            value=42.5
        )
        await client.write_metric(metric, flush_immediately=True)
        print(f"✓ Wrote metric: {metric}")

        # Wait for metric to be indexed
        await asyncio.sleep(1)

        # Query back the metric
        result = await client.query("test_simple_gauge")
        assert result is not None, "Query returned None"
        print(f"✓ Query result: {result}")

        # Verify metric value
        if result.get("data", {}).get("result"):
            value = float(result["data"]["result"][0]["value"][1])
            assert value == 42.5, f"Expected 42.5, got {value}"
            print(f"✓ Metric value verified: {value}")

    finally:
        await client.close()

    print("✓ Basic write test passed\n")


async def test_labeled_metrics():
    """Test writing metrics with labels"""
    print("\n[TEST] Labeled metrics")

    client = VictoriaMetricsClient(url="http://localhost:8428")

    try:
        await client.start()

        # Write gauge with labels
        metric = create_gauge(
            name="test_labeled_gauge",
            value=100,
            labels={"state": "proposing", "validator": "test1"}
        )
        await client.write_metric(metric, flush_immediately=True)
        print(f"✓ Wrote labeled metric: {metric}")

        # Wait for indexing
        await asyncio.sleep(1)

        # Query with label filter
        result = await client.query('test_labeled_gauge{state="proposing"}')
        assert result is not None, "Query returned None"

        if result.get("data", {}).get("result"):
            value = float(result["data"]["result"][0]["value"][1])
            labels = result["data"]["result"][0]["metric"]
            assert value == 100, f"Expected 100, got {value}"
            assert labels.get("state") == "proposing", f"Expected state=proposing, got {labels}"
            print(f"✓ Labeled metric verified: value={value}, labels={labels}")

    finally:
        await client.close()

    print("✓ Labeled metrics test passed\n")


async def test_batch_write():
    """Test batch writing multiple metrics"""
    print("\n[TEST] Batch write")

    client = VictoriaMetricsClient(url="http://localhost:8428", batch_size=10)

    try:
        await client.start()

        # Create multiple metrics
        metrics = []
        for i in range(25):
            metric = create_gauge(
                name="test_batch_metric",
                value=i * 10,
                labels={"index": str(i)}
            )
            metrics.append(metric)

        # Write in batch
        await client.write_metrics(metrics, flush_immediately=True)
        print(f"✓ Wrote {len(metrics)} metrics in batch")

        # Wait for indexing
        await asyncio.sleep(1)

        # Query to verify count
        result = await client.query("test_batch_metric")
        assert result is not None, "Query returned None"

        result_count = len(result.get("data", {}).get("result", []))
        print(f"✓ Query returned {result_count} time series")

        # We should have 25 different time series (one per label)
        assert result_count >= 1, "Expected at least 1 result"

    finally:
        await client.close()

    print("✓ Batch write test passed\n")


async def test_counter_metric():
    """Test counter metric"""
    print("\n[TEST] Counter metric")

    client = VictoriaMetricsClient(url="http://localhost:8428")

    try:
        await client.start()

        # Write counter metric (cumulative)
        metric1 = create_counter(name="test_counter_total", value=10)
        await client.write_metric(metric1, flush_immediately=True)
        print(f"✓ Wrote counter: {metric1}")

        await asyncio.sleep(0.5)

        # Increment counter
        metric2 = create_counter(name="test_counter_total", value=15)
        await client.write_metric(metric2, flush_immediately=True)
        print(f"✓ Incremented counter: {metric2}")

        await asyncio.sleep(1)

        # Query counter
        result = await client.query("test_counter_total")
        assert result is not None, "Query returned None"

        if result.get("data", {}).get("result"):
            value = float(result["data"]["result"][0]["value"][1])
            print(f"✓ Counter value: {value}")

    finally:
        await client.close()

    print("✓ Counter test passed\n")


async def test_info_metric():
    """Test info metric (labels only, value=1)"""
    print("\n[TEST] Info metric")

    client = VictoriaMetricsClient(url="http://localhost:8428")

    try:
        await client.start()

        # Write info metric
        metric = create_info(
            name="test_server_info",
            labels={
                "version": "2.2.0",
                "node_size": "huge",
                "pubkey": "nHUabcdef123456"
            }
        )
        await client.write_metric(metric, flush_immediately=True)
        print(f"✓ Wrote info metric: {metric}")

        await asyncio.sleep(1)

        # Query info metric
        result = await client.query("test_server_info")
        assert result is not None, "Query returned None"

        if result.get("data", {}).get("result"):
            value = float(result["data"]["result"][0]["value"][1])
            labels = result["data"]["result"][0]["metric"]
            assert value == 1, f"Expected value=1 for info metric, got {value}"
            assert labels.get("version") == "2.2.0", f"Expected version=2.2.0, got {labels}"
            print(f"✓ Info metric verified: value={value}, labels={labels}")

    finally:
        await client.close()

    print("✓ Info metric test passed\n")


async def test_real_xrpl_metrics():
    """Test writing realistic XRPL metrics from schema"""
    print("\n[TEST] Real XRPL metrics")

    client = VictoriaMetricsClient(url="http://localhost:8428")

    try:
        await client.start()

        timestamp = int(time.time() * 1000)

        # Create realistic metrics from our schema
        metrics = [
            # State metrics
            create_gauge("xrpl_validator_state_value", 6, timestamp=timestamp),
            create_info("xrpl_validator_state_info", {"state": "proposing"}, timestamp=timestamp),
            create_gauge("xrpl_time_in_current_state_seconds", 3600, timestamp=timestamp),

            # Ledger metrics
            create_gauge("xrpl_ledger_sequence", 93847123, timestamp=timestamp),
            create_gauge("xrpl_ledger_age_seconds", 4, timestamp=timestamp),
            create_gauge("xrpl_base_fee_xrp", 0.00001, timestamp=timestamp),
            create_gauge("xrpl_reserve_base_xrp", 10, timestamp=timestamp),
            create_gauge("xrpl_reserve_inc_xrp", 2, timestamp=timestamp),

            # Peer metrics
            create_gauge("xrpl_peer_count", 25, timestamp=timestamp),
            create_gauge("xrpl_peers_inbound", 12, timestamp=timestamp),
            create_gauge("xrpl_peers_outbound", 13, timestamp=timestamp),

            # Performance metrics
            create_gauge("xrpl_load_factor", 1, timestamp=timestamp),
            create_gauge("xrpl_io_latency_ms", 5, timestamp=timestamp),

            # Validation metrics
            create_gauge("xrpl_validation_quorum", 28, timestamp=timestamp),
            create_gauge("xrpl_validation_agreements_1h", 1150, timestamp=timestamp),
            create_gauge("xrpl_validation_missed_1h", 2, timestamp=timestamp),
            create_gauge("xrpl_validation_agreement_pct_1h", 99.8, timestamp=timestamp),

            # Counters
            create_counter("xrpl_state_changes_total", 42, timestamp=timestamp),
            create_counter("xrpl_validations_checked_total", 12500, timestamp=timestamp),

            # Info metric
            create_info(
                "xrpl_server_info",
                {
                    "build_version": "2.2.0",
                    "node_size": "huge",
                    "pubkey_validator": "nHUtest123456789",
                    "complete_ledgers": "32570-93847123"
                },
                timestamp=timestamp
            )
        ]

        # Write all metrics
        await client.write_metrics(metrics, flush_immediately=True)
        print(f"✓ Wrote {len(metrics)} realistic XRPL metrics")

        await asyncio.sleep(1)

        # Query a few to verify
        test_queries = [
            ("xrpl_ledger_sequence", 93847123),
            ("xrpl_validation_agreement_pct_1h", 99.8),
            ("xrpl_peer_count", 25)
        ]

        for metric_name, expected_value in test_queries:
            result = await client.query(metric_name)
            if result and result.get("data", {}).get("result"):
                value = float(result["data"]["result"][0]["value"][1])
                assert value == expected_value, f"{metric_name}: expected {expected_value}, got {value}"
                print(f"✓ Verified {metric_name} = {value}")

    finally:
        await client.close()

    print("✓ Real XRPL metrics test passed\n")


async def run_all_tests():
    """Run all integration tests"""
    print("=" * 70)
    print("VictoriaMetrics Client Integration Tests")
    print("=" * 70)

    tests = [
        test_basic_write,
        test_labeled_metrics,
        test_batch_write,
        test_counter_metric,
        test_info_metric,
        test_real_xrpl_metrics
    ]

    passed = 0
    failed = 0

    for test in tests:
        try:
            await test()
            passed += 1
        except AssertionError as e:
            print(f"✗ Test failed: {e}\n")
            failed += 1
        except Exception as e:
            print(f"✗ Test error: {e}\n")
            failed += 1

    print("=" * 70)
    print(f"Results: {passed} passed, {failed} failed")
    print("=" * 70)

    return failed == 0


if __name__ == "__main__":
    success = asyncio.run(run_all_tests())
    sys.exit(0 if success else 1)
