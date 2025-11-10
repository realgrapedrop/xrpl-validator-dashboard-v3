#!/usr/bin/env python3
"""
HTTP Poller for XRPL Metrics

Polls rippled HTTP/WebSocket API for metrics not available via real-time streams.
Runs periodic polling tasks at different intervals.
"""

import asyncio
import json
import logging
import os
import subprocess
import time
from pathlib import Path
from typing import Optional, Dict, List

from clients.victoria_client import VictoriaMetricsClient, create_gauge, create_counter, create_info
from clients.xrpl_client import XRPLWebSocketClient


logger = logging.getLogger(__name__)


# Drops to XRP conversion
DROPS_PER_XRP = 1_000_000


def get_directory_size(path: str) -> int:
    """
    Calculate total size of a directory (including subdirectories)

    Args:
        path: Directory path to calculate size for

    Returns:
        Total size in bytes, or 0 if directory doesn't exist or error occurs
    """
    try:
        total_size = 0
        dir_path = Path(path)

        if not dir_path.exists() or not dir_path.is_dir():
            return 0

        for entry in dir_path.rglob('*'):
            if entry.is_file():
                try:
                    total_size += entry.stat().st_size
                except (OSError, PermissionError):
                    # Skip files we can't read
                    pass

        return total_size
    except Exception as e:
        logger.debug(f"Error calculating directory size for {path}: {e}")
        return 0


class HTTPPoller:
    """
    Polls rippled for metrics not available via WebSocket streams

    Polling schedule:
    - server_info: Every 30 seconds (~11 metrics)
    - peers: Every 60 seconds (4 metrics)
    - server_state: Every 5 minutes + once at startup (6 metrics)
    """

    def __init__(
        self,
        xrpl_client: XRPLWebSocketClient,
        victoria_client: VictoriaMetricsClient,
        poll_interval_server_info: int = 5,
        poll_interval_peers: int = 60,
        poll_interval_server_state: int = 300,
        docker_container: Optional[str] = None
    ):
        """
        Initialize HTTP poller

        Args:
            xrpl_client: XRPL WebSocket client (also used for HTTP-style requests)
            victoria_client: VictoriaMetrics client for writing metrics
            poll_interval_server_info: Seconds between server_info polls (default: 30)
            poll_interval_peers: Seconds between peers polls (default: 60)
            poll_interval_server_state: Seconds between server_state polls (default: 300)
            docker_container: Optional Docker container name for peer metrics fallback
        """
        self.xrpl_client = xrpl_client
        self.victoria_client = victoria_client
        self.docker_container = docker_container

        self.poll_interval_server_info = poll_interval_server_info
        self.poll_interval_peers = poll_interval_peers
        self.poll_interval_server_state = poll_interval_server_state

        self._shutdown_event = asyncio.Event()
        self._tasks = []

        # Track last values for counters
        self._last_peer_disconnects = 0
        self._last_peer_disconnects_resources = 0
        self._last_jq_trans_overflow = 0

        # Server info cache (written once at startup)
        self._server_info_written = False

        logger.info(
            f"HTTPPoller initialized: server_info={poll_interval_server_info}s, "
            f"peers={poll_interval_peers}s, server_state={poll_interval_server_state}s"
        )

    async def start(self, shutdown_event: asyncio.Event):
        """
        Start all polling tasks

        Args:
            shutdown_event: Event to signal shutdown
        """
        self._shutdown_event = shutdown_event

        # Poll server_state immediately at startup for server info
        await self._poll_server_state_startup()

        # Start periodic polling tasks
        self._tasks = [
            asyncio.create_task(self._server_info_poller()),
            asyncio.create_task(self._peers_poller()),
            asyncio.create_task(self._server_state_poller())
        ]

        logger.info("HTTP polling tasks started")

    async def stop(self):
        """Stop all polling tasks"""
        logger.info("Stopping HTTP polling tasks...")

        for task in self._tasks:
            task.cancel()

        # Wait for tasks to complete
        await asyncio.gather(*self._tasks, return_exceptions=True)

        logger.info("HTTP polling tasks stopped")

    async def _server_info_poller(self):
        """
        Poll server_info every N seconds

        Metrics collected:
        - xrpl_peer_count
        - xrpl_load_factor
        - xrpl_io_latency_ms
        - xrpl_consensus_converge_time_seconds
        - xrpl_jq_trans_overflow_total (counter)
        - xrpl_peer_disconnects_total (counter)
        - xrpl_peer_disconnects_resources_total (counter)
        - xrpl_validator_uptime_seconds
        - xrpl_server_state_duration_seconds
        - xrpl_validation_quorum
        - xrpl_proposers
        """
        logger.info(f"server_info poller started (interval: {self.poll_interval_server_info}s)")

        try:
            while not self._shutdown_event.is_set():
                try:
                    server_info = await self.xrpl_client.get_server_info()

                    if server_info:
                        await self._process_server_info(server_info)
                    else:
                        logger.warning("server_info poll returned no data")

                except Exception as e:
                    logger.error(f"Error polling server_info: {e}")

                # Wait for next poll or shutdown
                try:
                    await asyncio.wait_for(
                        self._shutdown_event.wait(),
                        timeout=self.poll_interval_server_info
                    )
                except asyncio.TimeoutError:
                    pass

        except asyncio.CancelledError:
            logger.info("server_info poller cancelled")

    async def _peers_poller(self):
        """
        Poll peers command every N seconds

        Metrics collected:
        - xrpl_peers_inbound
        - xrpl_peers_outbound
        - xrpl_peers_insane
        - xrpl_peer_latency_p90_ms

        Note: peers command requires admin access and may not be available
        """
        logger.info(f"peers poller started (interval: {self.poll_interval_peers}s)")
        peers_unavailable_logged = False

        try:
            while not self._shutdown_event.is_set():
                try:
                    # Try API first
                    peers = await self.xrpl_client.get_peers()

                    # If API fails and Docker is configured, try docker exec fallback
                    if not peers and self.docker_container:
                        logger.debug("API peers failed, trying docker exec fallback...")
                        peers = self._get_peers_docker()
                        if peers:
                            logger.info("✓ Peer metrics collected via docker exec fallback")

                    if peers:
                        await self._process_peers(peers)
                        peers_unavailable_logged = False  # Reset if it works
                    elif not peers_unavailable_logged:
                        if self.docker_container:
                            logger.warning(
                                "peers command unavailable via API and docker exec - "
                                "skipping peer detail metrics"
                            )
                        else:
                            logger.warning(
                                "peers command unavailable (requires admin access) - "
                                "skipping peer detail metrics. Set RIPPLED_DOCKER_CONTAINER "
                                "env var for docker exec fallback"
                            )
                        peers_unavailable_logged = True

                except Exception as e:
                    if not peers_unavailable_logged:
                        logger.warning(f"peers command error (may need admin access): {e}")
                        peers_unavailable_logged = True

                # Wait for next poll or shutdown
                try:
                    await asyncio.wait_for(
                        self._shutdown_event.wait(),
                        timeout=self.poll_interval_peers
                    )
                except asyncio.TimeoutError:
                    pass

        except asyncio.CancelledError:
            logger.info("peers poller cancelled")

    async def _server_state_poller(self):
        """
        Poll server_state every N minutes

        Metrics collected:
        - xrpl_state_accounting_duration_seconds{state="..."}
        - xrpl_state_accounting_transitions{state="..."}
        - xrpl_ledger_db_bytes
        - xrpl_ledger_nudb_bytes
        - xrpl_initial_sync_duration_seconds
        """
        logger.info(f"server_state poller started (interval: {self.poll_interval_server_state}s)")

        try:
            while not self._shutdown_event.is_set():
                try:
                    from xrpl.models.requests.server_state import ServerState

                    response = await self.xrpl_client.request(ServerState())

                    if response.is_successful():
                        state_data = response.result.get('state', {})
                        await self._process_server_state(state_data)
                    else:
                        logger.warning("server_state poll failed")

                except Exception as e:
                    logger.error(f"Error polling server_state: {e}")

                # Wait for next poll or shutdown
                try:
                    await asyncio.wait_for(
                        self._shutdown_event.wait(),
                        timeout=self.poll_interval_server_state
                    )
                except asyncio.TimeoutError:
                    pass

        except asyncio.CancelledError:
            logger.info("server_state poller cancelled")

    async def _poll_server_state_startup(self):
        """
        Poll server_state once at startup for server info labels

        Writes xrpl_server_info metric with labels:
        - build_version
        - node_size
        - pubkey_validator
        - complete_ledgers
        """
        try:
            from xrpl.models.requests.server_state import ServerState

            response = await self.xrpl_client.request(ServerState())

            if response.is_successful():
                state_data = response.result.get('state', {})

                # Extract server info
                build_version = state_data.get('build_version', 'unknown')
                node_size = state_data.get('node_size', 'unknown')
                pubkey_validator = state_data.get('pubkey_validator', '')
                complete_ledgers = state_data.get('complete_ledgers', '')

                # Write server info metric
                timestamp_ms = int(time.time() * 1000)

                metric = create_info(
                    "xrpl_server_info",
                    {
                        "build_version": build_version,
                        "node_size": node_size,
                        "pubkey_validator": pubkey_validator,
                        "complete_ledgers": complete_ledgers
                    },
                    timestamp=timestamp_ms
                )

                await self.victoria_client.write_metric(metric, flush_immediately=False)
                self._server_info_written = True

                logger.info(
                    f"Server info: version={build_version}, node_size={node_size}, "
                    f"pubkey={pubkey_validator[:10]}..."
                )

        except Exception as e:
            logger.error(f"Error polling server_state at startup: {e}")

    async def _process_server_info(self, server_info: Dict):
        """Process server_info response and write metrics"""
        try:
            timestamp_ms = int(time.time() * 1000)

            # Extract metrics
            peer_count = server_info.get('peers', 0)
            load_factor = server_info.get('load_factor', 1)
            io_latency_ms = server_info.get('io_latency_ms', 0)

            # Last close info
            last_close = server_info.get('last_close', {})
            converge_time_s = last_close.get('converge_time_s', 0)
            proposers = last_close.get('proposers', 0)

            # Job queue
            jq_trans_overflow = server_info.get('jq_trans_overflow', 0)

            # Peer disconnects
            peer_disconnects = server_info.get('peer_disconnects', 0)
            peer_disconnects_resources = server_info.get('peer_disconnects_resources', 0)

            # Uptime
            uptime = server_info.get('uptime', 0)

            # Server state duration (microseconds → seconds)
            server_state_duration_us = server_info.get('server_state_duration_us', 0)
            server_state_duration_s = int(server_state_duration_us) / 1_000_000 if server_state_duration_us else 0

            # Validation quorum
            validation_quorum = server_info.get('validation_quorum', 0)

            # Server state (for State panel)
            # Note: External APIs always return "full" for healthy validators,
            # even when actively proposing. "proposing" is only visible via internal CLI.
            server_state = server_info.get('server_state', 'unknown').lower()
            STATE_VALUES = {
                'disconnected': 0, 'connected': 1, 'syncing': 2, 'tracking': 3,
                'full': 4, 'validating': 5, 'proposing': 6
            }
            state_value = STATE_VALUES.get(server_state, 0)

            # Build version and pubkey for Release/Pubkey panels
            build_version = server_info.get('build_version', 'unknown')
            pubkey_node = server_info.get('pubkey_node', '')

            # Prepare metrics
            metrics = [
                create_gauge("xrpl_peer_count", peer_count, timestamp=timestamp_ms),
                create_gauge("xrpl_load_factor", load_factor, timestamp=timestamp_ms),
                create_gauge("xrpl_io_latency_ms", io_latency_ms, timestamp=timestamp_ms),
                create_gauge("xrpl_consensus_converge_time_seconds", converge_time_s, timestamp=timestamp_ms),
                create_gauge("xrpl_validator_uptime_seconds", uptime, timestamp=timestamp_ms),
                create_gauge("xrpl_server_state_duration_seconds", server_state_duration_s, timestamp=timestamp_ms),
                create_gauge("xrpl_validation_quorum", validation_quorum, timestamp=timestamp_ms),
                create_gauge("xrpl_proposers", proposers, timestamp=timestamp_ms),
                # State metrics (updated every 30s via HTTP polling)
                create_gauge("xrpl_validator_state_value", state_value, timestamp=timestamp_ms),
                create_info("xrpl_validator_state_info", {
                    "state": server_state,
                    "build_version": build_version,
                    "pubkey_node": pubkey_node
                }, timestamp=timestamp_ms),
                create_gauge("xrpl_time_in_current_state_seconds", server_state_duration_s, timestamp=timestamp_ms)
            ]

            # Handle counters (write delta) - convert to int first
            jq_trans_overflow_int = int(jq_trans_overflow) if jq_trans_overflow else 0
            peer_disconnects_int = int(peer_disconnects) if peer_disconnects else 0
            peer_disconnects_resources_int = int(peer_disconnects_resources) if peer_disconnects_resources else 0

            if jq_trans_overflow_int > self._last_jq_trans_overflow:
                metrics.append(
                    create_counter("xrpl_jq_trans_overflow_total", jq_trans_overflow_int, timestamp=timestamp_ms)
                )
                self._last_jq_trans_overflow = jq_trans_overflow_int

            if peer_disconnects_int > self._last_peer_disconnects:
                metrics.append(
                    create_counter("xrpl_peer_disconnects_total", peer_disconnects_int, timestamp=timestamp_ms)
                )
                self._last_peer_disconnects = peer_disconnects_int

            if peer_disconnects_resources_int > self._last_peer_disconnects_resources:
                metrics.append(
                    create_counter("xrpl_peer_disconnects_resources_total", peer_disconnects_resources_int, timestamp=timestamp_ms)
                )
                self._last_peer_disconnects_resources = peer_disconnects_resources_int

            # Write metrics
            await self.victoria_client.write_metrics(metrics, flush_immediately=False)

            logger.debug(
                f"server_info: peers={peer_count}, load={load_factor}, "
                f"io_latency={io_latency_ms}ms, quorum={validation_quorum}"
            )

        except Exception as e:
            logger.error(f"Error processing server_info: {e}", exc_info=True)

    async def _process_peers(self, peers: List[Dict]):
        """Process peers response and write metrics"""
        try:
            timestamp_ms = int(time.time() * 1000)

            # Count peer types
            inbound_count = 0
            outbound_count = 0
            insane_count = 0
            latencies = []

            for peer in peers:
                # Check if peer is inbound (boolean field)
                if peer.get('inbound', False):
                    inbound_count += 1
                else:
                    outbound_count += 1

                # Check sanity
                if peer.get('sanity') == 'insane':
                    insane_count += 1

                # Collect latency
                latency = peer.get('latency')
                if latency is not None:
                    latencies.append(latency)

            # Calculate P90 latency
            peer_latency_p90 = 0
            if latencies:
                latencies.sort()
                p90_index = int(len(latencies) * 0.9)
                peer_latency_p90 = latencies[p90_index] if p90_index < len(latencies) else latencies[-1]

            # Prepare metrics
            metrics = [
                create_gauge("xrpl_peers_inbound", inbound_count, timestamp=timestamp_ms),
                create_gauge("xrpl_peers_outbound", outbound_count, timestamp=timestamp_ms),
                create_gauge("xrpl_peers_insane", insane_count, timestamp=timestamp_ms),
                create_gauge("xrpl_peer_latency_p90_ms", peer_latency_p90, timestamp=timestamp_ms)
            ]

            # Write metrics
            await self.victoria_client.write_metrics(metrics, flush_immediately=False)

            logger.debug(
                f"peers: inbound={inbound_count}, outbound={outbound_count}, "
                f"insane={insane_count}, p90_latency={peer_latency_p90}ms"
            )

        except Exception as e:
            logger.error(f"Error processing peers: {e}", exc_info=True)

    def _get_peers_docker(self) -> Optional[List[Dict]]:
        """
        Get peers via docker exec (fallback when API is restricted)

        Returns:
            List of peer dicts or None on error
        """
        if not self.docker_container:
            return None

        try:
            cmd = [
                "docker", "exec", self.docker_container,
                "rippled", "peers"
            ]

            result = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                timeout=10
            )

            if result.returncode != 0:
                logger.debug(f"Docker exec peers failed: {result.stderr}")
                return None

            # Parse JSON output
            data = json.loads(result.stdout)

            if data.get('result', {}).get('status') == 'success':
                peers = data['result'].get('peers', [])
                logger.debug(f"Got {len(peers)} peers via docker exec")
                return peers
            else:
                logger.debug(f"Docker exec peers returned non-success: {data}")
                return None

        except subprocess.TimeoutExpired:
            logger.warning(f"Docker exec peers timed out")
            return None
        except json.JSONDecodeError as e:
            logger.warning(f"Failed to parse docker exec output: {e}")
            return None
        except Exception as e:
            logger.debug(f"Docker exec peers error: {e}")
            return None

    async def _process_server_state(self, state_data: Dict):
        """Process server_state response and write metrics"""
        try:
            timestamp_ms = int(time.time() * 1000)

            metrics = []

            # State accounting
            state_accounting = state_data.get('state_accounting', {})
            for state_name, state_info in state_accounting.items():
                duration_us = state_info.get('duration_us', 0)
                duration_s = int(duration_us) / 1_000_000 if duration_us else 0
                transitions = int(state_info.get('transitions', 0)) if state_info.get('transitions') else 0

                metrics.append(
                    create_gauge(
                        "xrpl_state_accounting_duration_seconds",
                        duration_s,
                        labels={"state": state_name},
                        timestamp=timestamp_ms
                    )
                )
                metrics.append(
                    create_gauge(
                        "xrpl_state_accounting_transitions",
                        transitions,
                        labels={"state": state_name},
                        timestamp=timestamp_ms
                    )
                )

            # Database sizes (calculated from filesystem)
            # rippled doesn't expose these via API, so we calculate them directly
            # Use host bind mount paths (Docker maps /home/grapedrop/rippled/data -> /var/lib/rippled)
            ledger_db = get_directory_size("/home/grapedrop/rippled/data/db")
            nudb = get_directory_size("/home/grapedrop/rippled/data/db/nudb")

            metrics.append(create_gauge("xrpl_ledger_db_bytes", ledger_db, timestamp=timestamp_ms))
            metrics.append(create_gauge("xrpl_ledger_nudb_bytes", nudb, timestamp=timestamp_ms))

            # Initial sync duration
            initial_sync_duration_us = state_data.get('initial_sync_duration_us', 0)
            initial_sync_duration_s = int(initial_sync_duration_us) / 1_000_000 if initial_sync_duration_us else 0

            metrics.append(create_gauge("xrpl_initial_sync_duration_seconds", initial_sync_duration_s, timestamp=timestamp_ms))

            # Write metrics
            await self.victoria_client.write_metrics(metrics, flush_immediately=False)

            logger.debug(
                f"server_state: db_sizes={{ledger={ledger_db}, nudb={nudb}}}, "
                f"states={len(state_accounting)}"
            )

        except Exception as e:
            logger.error(f"Error processing server_state: {e}", exc_info=True)
