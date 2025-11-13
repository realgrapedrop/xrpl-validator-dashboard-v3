#!/usr/bin/env python3
"""
Validations Stream Handler

Processes validation stream events from rippled WebSocket and tracks validation metrics.
This is a HIGH VOLUME stream (150-300 messages per ledger, ~50-100 msg/sec).

Uses application-side windowing (v2 pattern):
- Track validations in time-windowed deques (1h, 24h)
- Calculate agreement %, agreements, missed in application
- Emit simple gauge metrics with pre-calculated values
- Dashboard queries just reference metric names
"""

import logging
import time
from collections import deque
from typing import Optional, TYPE_CHECKING

from clients.victoria_client import VictoriaMetricsClient, create_gauge, create_counter

if TYPE_CHECKING:
    from handlers.ledger_handler import LedgerHandler


logger = logging.getLogger(__name__)


class ValidationRecord:
    """Represents a single validation event"""
    def __init__(self, timestamp: float, ledger_index: int, agreed: bool):
        self.timestamp = timestamp
        self.ledger_index = ledger_index
        self.agreed = agreed


class ValidationsHandler:
    """
    Handles validation tracking with application-side windowing (v2 pattern)

    Subscribes to: 'validations' stream (validationReceived events)
    Tracks when our validator sends validations and compares hashes with consensus

    Metrics emitted (simple gauges):
    - xrpl_validation_agreement_pct_1h: Agreement % over last 1 hour
    - xrpl_validation_agreements_1h: Total agreements over last 1 hour
    - xrpl_validation_missed_1h: Missed validations over last 1 hour
    - xrpl_validation_agreement_pct_24h: Agreement % over last 24 hours
    - xrpl_validation_agreements_24h: Total agreements over last 24 hours
    - xrpl_validation_missed_24h: Missed validations over last 24 hours
    """

    def __init__(
        self,
        victoria_client: VictoriaMetricsClient,
        ledger_handler: Optional['LedgerHandler'] = None,
        our_validator_key: Optional[str] = None
    ):
        """
        Initialize validations handler

        Args:
            victoria_client: VictoriaMetrics client for writing metrics
            ledger_handler: Reference to ledger handler for consensus hash lookups
            our_validator_key: Our validator's public key (master_key or validation_public_key)
        """
        self.victoria_client = victoria_client
        self.ledger_handler = ledger_handler
        self.our_validator_key = our_validator_key

        # Time-windowed validation tracking
        self._validations_1h: deque[ValidationRecord] = deque()
        self._validations_24h: deque[ValidationRecord] = deque()

        # Metrics write control
        self._last_metrics_write = time.time()
        self._metrics_write_interval = 10  # Write metrics every 10 seconds

        # De-duplication tracking (prevent counting same ledger twice)
        self._seen_ledgers = set()
        self._seen_ledgers_max_size = 2000  # Keep last 2000 ledger indices

        # Time window constants (in seconds)
        self._window_1h = 3600
        self._window_24h = 86400

        # Counter for total validations checked (ALL validations from network)
        self._validations_checked_total = 0

        # Counter for total validations (for rate calculation - only our validator)
        self._validations_total = 0

        logger.info(
            f"ValidationsHandler initialized (v2 pattern with time windows) "
            f"(validator_key={'configured' if our_validator_key else 'not set'})"
        )

    async def recover_from_victoria_metrics(self):
        """
        Recover validation history from VictoriaMetrics on startup

        Queries the last 24 hours of xrpl_validation_event metrics and rebuilds
        the 1h and 24h deques. Also recovers the total validations checked counter.
        This enables the dashboard to show correct agreement percentages and
        validation counts immediately after a restart instead of starting from 0.

        Called during monitor initialization.
        """
        try:
            logger.info("Recovering validation history from VictoriaMetrics...")

            # Step 1: Recover total validations checked counter (network-wide, not validator-specific)
            await self._recover_validations_checked_counter()

            # Step 2: Recover validator-specific validation windows (requires validator key)
            if not self.our_validator_key:
                logger.info("Skipping validator validation window recovery: no validator key configured")
                return

            current_time = time.time()
            start_time = int(current_time - self._window_24h)  # 24 hours ago
            end_time = int(current_time)

            # Query for validation events
            # Use 3s step to capture all validation events (ledgers close every ~3-4s)
            # This ensures we don't lose any events due to downsampling
            result = await self.victoria_client.query_range(
                query="xrpl_validation_event",
                start=start_time,
                end=end_time,
                step="3s"
            )

            if not result or result.get('status') != 'success':
                logger.warning("Failed to query validation history from VictoriaMetrics")
                return

            # Parse response
            data = result.get('data', {})
            results = data.get('result', [])

            if not results:
                logger.info("No historical validation data found in VictoriaMetrics")
                return

            # Extract validation records from all result series
            recovered_records = []

            for series in results:
                metric_labels = series.get('metric', {})
                ledger_index = metric_labels.get('ledger_index')
                agreed_str = metric_labels.get('agreed')
                values = series.get('values', [])

                if not ledger_index or agreed_str is None:
                    continue

                # Parse agreed status
                agreed = agreed_str.lower() == 'true'
                ledger_index = int(ledger_index)

                # Extract timestamp from first value in series
                # Format: [[timestamp_seconds, value], ...]
                if values:
                    timestamp_seconds = float(values[0][0])
                    record = ValidationRecord(
                        timestamp=timestamp_seconds,
                        ledger_index=ledger_index,
                        agreed=agreed
                    )
                    recovered_records.append(record)

            if not recovered_records:
                logger.info("No validation records recovered from VictoriaMetrics")
                return

            # Sort by timestamp (oldest first)
            recovered_records.sort(key=lambda r: r.timestamp)

            # Populate deques with records within time windows
            cutoff_1h = current_time - self._window_1h
            cutoff_24h = current_time - self._window_24h

            for record in recovered_records:
                # Add to 24h window if within range
                if record.timestamp >= cutoff_24h:
                    self._validations_24h.append(record)
                    self._seen_ledgers.add(record.ledger_index)

                # Add to 1h window if within range
                if record.timestamp >= cutoff_1h:
                    self._validations_1h.append(record)

            # Update total validations counter
            self._validations_total = len(self._validations_24h)

            # Log recovery statistics
            stats_1h = self._calculate_window_stats(self._validations_1h)
            stats_24h = self._calculate_window_stats(self._validations_24h)

            logger.info(
                f"Successfully recovered {len(recovered_records)} validation events from VictoriaMetrics. "
                f"1h window: {stats_1h[0]} total ({stats_1h[1]} agreed, {stats_1h[3]:.1f}%), "
                f"24h window: {stats_24h[0]} total ({stats_24h[1]} agreed, {stats_24h[3]:.1f}%)"
            )

            # Immediately write recovered metrics to VictoriaMetrics so dashboard shows correct values
            await self._write_metrics()
            logger.info("Recovered validation metrics written to VictoriaMetrics")

        except Exception as e:
            logger.error(f"Error recovering validation history from VictoriaMetrics: {e}", exc_info=True)

    async def _recover_validations_checked_counter(self):
        """
        Recover the total validations checked counter from VictoriaMetrics

        Queries the most recent value of xrpl_validations_checked_total and
        initializes the counter with that value. This ensures the counter
        continues from where it left off instead of resetting to 0 on restart.
        """
        try:
            # Query the last value of the validations checked counter
            result = await self.victoria_client.query("xrpl_validations_checked_total")

            if not result or result.get('status') != 'success':
                logger.info("No previous validations checked counter found in VictoriaMetrics (starting from 0)")
                return

            # Parse response
            data = result.get('data', {})
            results = data.get('result', [])

            if not results:
                logger.info("No previous validations checked counter found in VictoriaMetrics (starting from 0)")
                return

            # Get the value from the first result
            # Format: {"metric": {...}, "value": [timestamp, "value_string"]}
            value_pair = results[0].get('value', [])
            if len(value_pair) >= 2:
                recovered_value = int(float(value_pair[1]))
                self._validations_checked_total = recovered_value
                logger.info(f"Recovered validations checked counter: {recovered_value:,}")
            else:
                logger.info("No previous validations checked counter found in VictoriaMetrics (starting from 0)")

        except Exception as e:
            logger.error(f"Error recovering validations checked counter: {e}", exc_info=True)

    async def handle(self, message: dict):
        """
        Handle validation stream message

        Expected message format:
        {
            "type": "validationReceived",
            "validation_public_key": "n9...",  # ephemeral key
            "master_key": "nH...",              # permanent master key
            "ledger_index": 93847123,
            "ledger_hash": "ABC...",
            "flags": 1
        }

        Logic:
        1. Check if validation is from our validator (match master_key or validation_public_key)
        2. Look up consensus hash from ledger_handler to determine agreement
        3. Create ValidationRecord and add to time-windowed deques
        4. Prune old records outside time windows
        5. Write metrics periodically

        Args:
            message: Validation event message from rippled
        """
        try:
            # Extract fields
            validation_public_key = message.get('validation_public_key')
            master_key = message.get('master_key')
            ledger_index = message.get('ledger_index')
            validation_ledger_hash = message.get('ledger_hash')

            if not ledger_index:
                logger.warning(f"Validation message missing ledger_index: {message}")
                return

            # Increment counter for ALL validations checked (network-wide)
            self._validations_checked_total += 1

            # Skip if no validator key configured
            if not self.our_validator_key:
                return

            # Check if this validation is from our validator
            is_our_validator = (
                (validation_public_key and validation_public_key == self.our_validator_key) or
                (master_key and master_key == self.our_validator_key)
            )

            if not is_our_validator:
                # Not from our validator - skip
                return

            # De-duplicate: only count each ledger once
            if ledger_index in self._seen_ledgers:
                logger.debug(f"Skipping duplicate validation for ledger {ledger_index}")
                return

            # Mark as seen
            self._seen_ledgers.add(ledger_index)

            # Clean up old entries if set gets too large
            if len(self._seen_ledgers) > self._seen_ledgers_max_size:
                # Remove oldest 500 entries
                sorted_ledgers = sorted(self._seen_ledgers)
                for old_ledger in sorted_ledgers[:500]:
                    self._seen_ledgers.discard(old_ledger)

            # Determine if we agreed with consensus
            agreed = True  # Default: assume agreement
            if self.ledger_handler and validation_ledger_hash:
                consensus_hash = self.ledger_handler.get_consensus_hash(ledger_index)

                if consensus_hash:
                    if validation_ledger_hash == consensus_hash:
                        # Our validation matched consensus!
                        agreed = True
                        logger.debug(f"Ledger {ledger_index}: AGREED (hash match)")
                    else:
                        # We validated but disagreed with consensus
                        agreed = False
                        logger.debug(
                            f"Ledger {ledger_index}: DISAGREED "
                            f"(ours: {validation_ledger_hash[:8]}..., "
                            f"consensus: {consensus_hash[:8]}...)"
                        )

            # Create validation record
            current_time = time.time()
            record = ValidationRecord(
                timestamp=current_time,
                ledger_index=ledger_index,
                agreed=agreed
            )

            # Increment total validations counter
            self._validations_total += 1

            # Add to time-windowed deques
            self._validations_1h.append(record)
            self._validations_24h.append(record)

            # Write individual validation event to VictoriaMetrics for persistence
            # This allows recovery of validation history on restart
            await self._write_validation_event(record)

            # Prune old records outside time windows
            self._prune_old_records()

            # Write metrics immediately for real-time dashboard updates
            # This is safe since we only track OUR validator's validations (~every 3-5 seconds)
            await self._write_metrics()
            self._last_metrics_write = current_time

        except Exception as e:
            logger.error(f"Error handling validation event: {e}", exc_info=True)

    def _prune_old_records(self):
        """Remove records outside time windows"""
        current_time = time.time()

        # Prune 1h window
        while self._validations_1h and (current_time - self._validations_1h[0].timestamp) > self._window_1h:
            self._validations_1h.popleft()

        # Prune 24h window
        while self._validations_24h and (current_time - self._validations_24h[0].timestamp) > self._window_24h:
            self._validations_24h.popleft()

    def _calculate_window_stats(self, window_deque: deque) -> tuple[int, int, int, float]:
        """
        Calculate statistics for a time window

        Args:
            window_deque: Deque containing ValidationRecord objects

        Returns:
            Tuple of (total_validations, agreements, missed, agreement_pct)
        """
        if not window_deque:
            return (0, 0, 0, 0.0)

        total = len(window_deque)
        agreed = sum(1 for record in window_deque if record.agreed)
        missed = total - agreed
        agreement_pct = (agreed / total * 100) if total > 0 else 0.0

        return (total, agreed, missed, agreement_pct)

    async def _write_validation_event(self, record: ValidationRecord):
        """
        Write individual validation event to VictoriaMetrics for persistence

        This stores each validation with labels for ledger_index and agreed status.
        Enables historical recovery on restart by querying VictoriaMetrics.

        Args:
            record: ValidationRecord containing timestamp, ledger_index, and agreed status
        """
        try:
            timestamp_ms = int(record.timestamp * 1000)

            # Write validation event with labels
            # Value: 1=agreed, 0=disagreed
            metric = create_gauge(
                "xrpl_validation_event",
                1 if record.agreed else 0,
                labels={
                    "ledger_index": str(record.ledger_index),
                    "agreed": "true" if record.agreed else "false"
                },
                timestamp=timestamp_ms
            )

            await self.victoria_client.write_metric(metric, flush_immediately=False)

        except Exception as e:
            logger.error(f"Error writing validation event to VictoriaMetrics: {e}", exc_info=True)

    async def _write_metrics(self):
        """Write validation gauge metrics to VictoriaMetrics"""
        try:
            timestamp_ms = int(time.time() * 1000)

            # Calculate stats for both windows
            stats_1h = self._calculate_window_stats(self._validations_1h)
            stats_24h = self._calculate_window_stats(self._validations_24h)

            total_1h, agreed_1h, missed_1h, pct_1h = stats_1h
            total_24h, agreed_24h, missed_24h, pct_24h = stats_24h

            metrics = [
                # Total validations checked from network (ALL validators)
                create_counter(
                    "xrpl_validations_checked_total",
                    self._validations_checked_total,
                    timestamp=timestamp_ms
                ),
                # Total validations counter (for rate calculation - our validator only)
                create_counter(
                    "xrpl_validations_total",
                    self._validations_total,
                    timestamp=timestamp_ms
                ),
                # 1 hour window
                create_gauge(
                    "xrpl_validation_agreement_pct_1h",
                    pct_1h,
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_agreements_1h",
                    agreed_1h,
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_missed_1h",
                    missed_1h,
                    timestamp=timestamp_ms
                ),
                # 24 hour window
                create_gauge(
                    "xrpl_validation_agreement_pct_24h",
                    pct_24h,
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_agreements_24h",
                    agreed_24h,
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_missed_24h",
                    missed_24h,
                    timestamp=timestamp_ms
                ),
            ]

            # Write to VictoriaMetrics
            await self.victoria_client.write_metrics(metrics, flush_immediately=False)

            logger.debug(
                f"Validation metrics: 1h({total_1h} total, {agreed_1h} agreed, {pct_1h:.1f}%), "
                f"24h({total_24h} total, {agreed_24h} agreed, {pct_24h:.1f}%)"
            )

        except Exception as e:
            logger.error(f"Error writing validation metrics: {e}", exc_info=True)

    async def flush_metrics(self):
        """Force immediate write of metrics (called on shutdown)"""
        await self._write_metrics()

    def set_ledger_handler(self, ledger_handler: 'LedgerHandler'):
        """
        Set reference to ledger handler for consensus hash lookups

        Args:
            ledger_handler: LedgerHandler instance
        """
        self.ledger_handler = ledger_handler
        logger.info("Ledger handler reference set for validation hash comparison")

    def set_our_validator_key(self, key: str):
        """
        Set our validator's public key

        Args:
            key: Validator public key (starts with 'nH')
        """
        self.our_validator_key = key
        logger.info(f"Our validator key set: {key}")

    def __repr__(self) -> str:
        stats_1h = self._calculate_window_stats(self._validations_1h)
        return (
            f"ValidationsHandler(1h: {stats_1h[0]} total, {stats_1h[1]} agreed, "
            f"{stats_1h[3]:.1f}%)"
        )
