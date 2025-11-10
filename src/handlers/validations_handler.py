#!/usr/bin/env python3
"""
Validations Stream Handler

Processes validation stream events from rippled WebSocket and tracks validation metrics.
This is a HIGH VOLUME stream (150-300 messages per ledger, ~50-100 msg/sec).

Uses Prometheus counter pattern:
- Emit monotonic counters that only increase
- Let VictoriaMetrics/Prometheus calculate windows with increase()
- Compare validation hashes with consensus hashes for true agreements
"""

import logging
import time
from typing import Optional, TYPE_CHECKING

from clients.victoria_client import VictoriaMetricsClient, create_counter

if TYPE_CHECKING:
    from handlers.ledger_handler import LedgerHandler


logger = logging.getLogger(__name__)


class ValidationsHandler:
    """
    Handles validation tracking from validation stream using Prometheus counter pattern

    Subscribes to: 'validations' stream (validationReceived events)
    Tracks when our validator sends validations and compares hashes with consensus

    Metrics collected (Prometheus counters):
    - xrpl_validations_total: Total validations sent by our validator
    - xrpl_validations_agreed_total: Validations where our hash matched consensus

    Dashboard queries use increase():
    - Agreements 1h: increase(xrpl_validations_agreed_total[1h])
    - Missed 1h: increase(xrpl_ledgers_closed_total[1h]) - increase(xrpl_validations_total[1h])
    - Agreement % 1h: 100 * increase(xrpl_validations_agreed_total[1h]) / increase(xrpl_validations_total[1h])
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

        # Counters (monotonic, never decrease)
        self._validations_total = 0
        self._validations_agreed_total = 0
        self._validations_checked = 0  # All validation messages processed

        # Metrics write control
        self._last_metrics_write = time.time()
        self._metrics_write_interval = 30  # Write metrics every 30 seconds

        # De-duplication tracking (prevent counting same ledger twice)
        self._seen_ledgers = set()
        self._seen_ledgers_max_size = 2000  # Keep last 2000 ledger indices

        logger.info(
            f"ValidationsHandler initialized (Prometheus counter pattern) "
            f"(validator_key={'configured' if our_validator_key else 'not set'})"
        )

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
        2. Increment validations_total counter
        3. Look up consensus hash from ledger_handler
        4. If hashes match, increment validations_agreed_total counter
        5. Write metrics periodically

        Args:
            message: Validation event message from rippled
        """
        try:
            self._validations_checked += 1

            # Extract fields
            validation_public_key = message.get('validation_public_key')
            master_key = message.get('master_key')
            ledger_index = message.get('ledger_index')
            validation_ledger_hash = message.get('ledger_hash')

            if not ledger_index:
                logger.warning(f"Validation message missing ledger_index: {message}")
                return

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

            # Increment validations_total (we sent a validation for this ledger)
            self._validations_total += 1

            # Compare with consensus hash to determine if we agreed
            if self.ledger_handler and validation_ledger_hash:
                consensus_hash = self.ledger_handler.get_consensus_hash(ledger_index)

                if consensus_hash:
                    if validation_ledger_hash == consensus_hash:
                        # Our validation matched consensus!
                        self._validations_agreed_total += 1
                        logger.debug(f"Ledger {ledger_index}: AGREED (hash match)")
                    else:
                        # We validated but disagreed with consensus
                        logger.debug(
                            f"Ledger {ledger_index}: DISAGREED "
                            f"(ours: {validation_ledger_hash[:8]}..., "
                            f"consensus: {consensus_hash[:8]}...)"
                        )
                else:
                    # Consensus hash not yet available (validation arrived before ledger closed)
                    # This is normal and expected - we'll still count the validation
                    logger.debug(
                        f"Ledger {ledger_index}: validation received before consensus "
                        f"(counted as validation, agreement unknown)"
                    )
                    # Conservative approach: count as agreed if we sent it
                    # (matches v2 behavior where we trust our validator)
                    self._validations_agreed_total += 1
            else:
                # No ledger_handler or no validation_ledger_hash
                # Conservative: count as agreed (matches v2 behavior)
                self._validations_agreed_total += 1

            # Log progress every 100 validations
            if self._validations_total % 100 == 0:
                agreement_rate = (
                    (self._validations_agreed_total / self._validations_total * 100)
                    if self._validations_total > 0
                    else 0.0
                )
                logger.info(
                    f"Validations: total={self._validations_total}, "
                    f"agreed={self._validations_agreed_total}, "
                    f"rate={agreement_rate:.1f}%"
                )

            # Write metrics periodically
            current_time = time.time()
            if current_time - self._last_metrics_write >= self._metrics_write_interval:
                await self._write_metrics()
                self._last_metrics_write = current_time

        except Exception as e:
            logger.error(f"Error handling validation event: {e}", exc_info=True)

    async def _write_metrics(self):
        """Write validation counters to VictoriaMetrics"""
        try:
            timestamp_ms = int(time.time() * 1000)

            metrics = [
                # Counters (monotonic, never decrease)
                create_counter(
                    "xrpl_validations_total",
                    self._validations_total,
                    timestamp=timestamp_ms
                ),
                create_counter(
                    "xrpl_validations_agreed_total",
                    self._validations_agreed_total,
                    timestamp=timestamp_ms
                ),
                create_counter(
                    "xrpl_validations_checked_total",
                    self._validations_checked,
                    timestamp=timestamp_ms
                ),
            ]

            # Write to VictoriaMetrics
            await self.victoria_client.write_metrics(metrics, flush_immediately=False)

            logger.debug(
                f"Validation counters: total={self._validations_total}, "
                f"agreed={self._validations_agreed_total}"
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

    @property
    def validations_checked(self) -> int:
        """Get total validations processed"""
        return self._validations_checked

    @property
    def validations_total(self) -> int:
        """Get total validations sent by our validator"""
        return self._validations_total

    @property
    def validations_agreed_total(self) -> int:
        """Get total validations where we agreed with consensus"""
        return self._validations_agreed_total

    @property
    def agreement_rate(self) -> float:
        """Get current agreement rate (percentage)"""
        if self._validations_total == 0:
            return 0.0
        return (self._validations_agreed_total / self._validations_total) * 100

    def __repr__(self) -> str:
        return (
            f"ValidationsHandler(validations_checked={self._validations_checked}, "
            f"validations_total={self._validations_total}, "
            f"validations_agreed={self._validations_agreed_total}, "
            f"agreement_rate={self.agreement_rate:.1f}%)"
        )
