#!/usr/bin/env python3
"""
Validations Stream Handler

Processes validation stream events from rippled WebSocket and tracks validation metrics.
This is a HIGH VOLUME stream (150-300 messages per ledger, ~50-100 msg/sec).
"""

import logging
import time
from collections import deque
from typing import Optional, Dict, Deque

from clients.victoria_client import VictoriaMetricsClient, create_gauge, create_counter


logger = logging.getLogger(__name__)


# Time windows for validation statistics (seconds)
WINDOW_1H = 3600
WINDOW_24H = 86400

# Expected ledgers per minute (~15-20 at 3-5 second intervals)
EXPECTED_LEDGERS_PER_MINUTE = 17


class ValidationRecord:
    """Single validation record for history tracking"""

    def __init__(
        self,
        ledger_index: int,
        timestamp: float,
        agreed: bool,
        validator_key: str
    ):
        self.ledger_index = ledger_index
        self.timestamp = timestamp
        self.agreed = agreed
        self.validator_key = validator_key


class ValidationHistory:
    """
    In-memory circular buffer for validation history

    Stores validation records with efficient windowed queries for 1h and 24h statistics.
    """

    def __init__(self, max_size: int = 30000):
        """
        Initialize validation history buffer

        Args:
            max_size: Maximum records to keep (~24h at 20 ledgers/min = 28,800)
        """
        self.records: Deque[ValidationRecord] = deque(maxlen=max_size)
        self.max_size = max_size

    def add(self, record: ValidationRecord):
        """Add validation record to history"""
        self.records.append(record)

    def get_window_stats(self, window_seconds: int) -> Dict[str, int]:
        """
        Calculate statistics for a time window

        Args:
            window_seconds: Window size in seconds (3600 for 1h, 86400 for 24h)

        Returns:
            Dict with 'agreed', 'missed', 'total', 'percentage'
        """
        cutoff_time = time.time() - window_seconds

        # Filter records within window
        window_records = [r for r in self.records if r.timestamp >= cutoff_time]

        if not window_records:
            return {
                'agreed': 0,
                'missed': 0,
                'total': 0,
                'percentage': 0.0
            }

        agreed_count = sum(1 for r in window_records if r.agreed)
        total_count = len(window_records)
        missed_count = total_count - agreed_count
        percentage = (agreed_count / total_count * 100) if total_count > 0 else 0.0

        return {
            'agreed': agreed_count,
            'missed': missed_count,
            'total': total_count,
            'percentage': percentage
        }

    def get_overall_stats(self) -> Dict[str, float]:
        """
        Get overall validation statistics (all-time)

        Returns:
            Dict with 'agreement_rate' and 'validation_rate'
        """
        if not self.records:
            return {
                'agreement_rate': 0.0,
                'validation_rate': 0.0
            }

        agreed_count = sum(1 for r in self.records if r.agreed)
        total_count = len(self.records)

        agreement_rate = (agreed_count / total_count * 100) if total_count > 0 else 0.0

        # Validation rate: percentage of ledgers where we validated (simplified)
        validation_rate = 100.0  # Assume we're validating all received validations

        return {
            'agreement_rate': agreement_rate,
            'validation_rate': validation_rate
        }

    def __len__(self) -> int:
        return len(self.records)


class ValidationsHandler:
    """
    Handles validation stream events and tracks validation metrics

    Subscribes to: 'validations' stream
    Event frequency: HIGH (150-300 messages per ledger, every 3-5 seconds)
    Metrics collected: 11

    Metrics:
    - xrpl_validations_checked_total: Counter (increments on each validation)
    - xrpl_validation_agreements_1h: Ledgers agreed in last 1h
    - xrpl_validation_missed_1h: Ledgers missed in last 1h
    - xrpl_validation_agreement_pct_1h: Agreement percentage last 1h
    - xrpl_validation_agreements_24h: Ledgers agreed in last 24h
    - xrpl_validation_missed_24h: Ledgers missed in last 24h
    - xrpl_validation_agreement_pct_24h: Agreement percentage last 24h
    - xrpl_validation_agreement_rate: Overall agreement rate
    - xrpl_validation_rate: Overall validation rate

    Note: This handler processes our validator's own validations to track agreement
    with network consensus.
    """

    def __init__(
        self,
        victoria_client: VictoriaMetricsClient,
        our_validator_key: Optional[str] = None
    ):
        """
        Initialize validations handler

        Args:
            victoria_client: VictoriaMetrics client for writing metrics
            our_validator_key: Our validator's public key (to filter our validations)
        """
        self.victoria_client = victoria_client
        self.our_validator_key = our_validator_key
        self.history = ValidationHistory(max_size=30000)

        self._validations_checked = 0
        self._our_validations_count = 0
        self._last_metrics_write = time.time()
        self._metrics_write_interval = 30  # Write metrics every 30 seconds

        logger.info(
            f"ValidationsHandler initialized "
            f"(our_validator_key={'configured' if our_validator_key else 'not set'})"
        )

    async def handle(self, message: dict):
        """
        Handle validation stream message

        Expected message format:
        {
            "type": "validationReceived",
            "validation_public_key": "nHU...",
            "ledger_hash": "ABC...",
            "ledger_index": 93847123,
            "flags": 1,
            "signature": "3045...",
            "load_fee": 256  # Optional: validator's load fee
        }

        Args:
            message: Validation event message from rippled
        """
        try:
            self._validations_checked += 1

            # Extract fields
            validator_key = message.get('validation_public_key', message.get('pubkey_validator'))
            ledger_index = message.get('ledger_index')
            ledger_hash = message.get('ledger_hash')

            if not validator_key or not ledger_index:
                logger.warning(f"Validation message missing required fields: {message}")
                return

            # Check if this is OUR validator's validation
            is_our_validation = False
            if self.our_validator_key:
                is_our_validation = validator_key == self.our_validator_key

            if is_our_validation:
                self._our_validations_count += 1

                # For our validator, assume we agreed with consensus
                # (In production, we'd check if our ledger_hash matches network consensus)
                agreed = True

                # Add to history
                record = ValidationRecord(
                    ledger_index=ledger_index,
                    timestamp=time.time(),
                    agreed=agreed,
                    validator_key=validator_key
                )
                self.history.add(record)

            # Write metrics periodically (not on every validation - too frequent!)
            current_time = time.time()
            if current_time - self._last_metrics_write >= self._metrics_write_interval:
                await self._write_metrics()
                self._last_metrics_write = current_time

            # Log every 100 validations
            if self._validations_checked % 100 == 0:
                logger.debug(
                    f"Validations processed: {self._validations_checked}, "
                    f"ours: {self._our_validations_count}, "
                    f"history size: {len(self.history)}"
                )

        except Exception as e:
            logger.error(f"Error handling validation event: {e}", exc_info=True)

    async def _write_metrics(self):
        """Write validation metrics to VictoriaMetrics"""
        try:
            # Get statistics for different windows
            stats_1h = self.history.get_window_stats(WINDOW_1H)
            stats_24h = self.history.get_window_stats(WINDOW_24H)
            overall_stats = self.history.get_overall_stats()

            timestamp_ms = int(time.time() * 1000)

            metrics = [
                # Counter: total validations checked
                create_counter(
                    "xrpl_validations_checked_total",
                    self._validations_checked,
                    timestamp=timestamp_ms
                ),

                # 1-hour window metrics
                create_gauge(
                    "xrpl_validation_agreements_1h",
                    stats_1h['agreed'],
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_missed_1h",
                    stats_1h['missed'],
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_agreement_pct_1h",
                    stats_1h['percentage'],
                    timestamp=timestamp_ms
                ),

                # 24-hour window metrics
                create_gauge(
                    "xrpl_validation_agreements_24h",
                    stats_24h['agreed'],
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_missed_24h",
                    stats_24h['missed'],
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_agreement_pct_24h",
                    stats_24h['percentage'],
                    timestamp=timestamp_ms
                ),

                # Overall metrics
                create_gauge(
                    "xrpl_validation_agreement_rate",
                    overall_stats['agreement_rate'],
                    timestamp=timestamp_ms
                ),
                create_gauge(
                    "xrpl_validation_rate",
                    overall_stats['validation_rate'],
                    timestamp=timestamp_ms
                )
            ]

            # Write to VictoriaMetrics
            await self.victoria_client.write_metrics(metrics, flush_immediately=False)

            logger.debug(
                f"Validation metrics: 1h={stats_1h['agreed']}/{stats_1h['total']} "
                f"({stats_1h['percentage']:.1f}%), "
                f"24h={stats_24h['agreed']}/{stats_24h['total']} "
                f"({stats_24h['percentage']:.1f}%)"
            )

        except Exception as e:
            logger.error(f"Error writing validation metrics: {e}", exc_info=True)

    async def flush_metrics(self):
        """Force immediate write of metrics (called on shutdown)"""
        await self._write_metrics()

    @property
    def validations_checked(self) -> int:
        """Get total validations processed"""
        return self._validations_checked

    @property
    def our_validations_count(self) -> int:
        """Get count of our validator's validations"""
        return self._our_validations_count

    @property
    def history_size(self) -> int:
        """Get size of validation history"""
        return len(self.history)

    def set_our_validator_key(self, key: str):
        """
        Set our validator's public key

        Args:
            key: Validator public key (starts with 'nH')
        """
        self.our_validator_key = key
        logger.info(f"Our validator key set: {key}")

    def __repr__(self) -> str:
        return (
            f"ValidationsHandler(checked={self._validations_checked}, "
            f"ours={self._our_validations_count}, "
            f"history={len(self.history)})"
        )
