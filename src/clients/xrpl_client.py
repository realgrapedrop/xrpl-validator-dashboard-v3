#!/usr/bin/env python3
"""
XRPL WebSocket Client Wrapper

Async client for connecting to rippled via WebSocket and subscribing to real-time streams.
Wraps xrpl-py's AsyncWebsocketClient with additional features for the monitor.
"""

import asyncio
import logging
from typing import Dict, List, Optional, Callable, Any
from datetime import datetime

import httpx
from xrpl.asyncio.clients import AsyncWebsocketClient
from xrpl.models.requests import Subscribe, StreamParameter
from xrpl.models.response import Response


logger = logging.getLogger(__name__)


class XRPLWebSocketClient:
    """
    Async WebSocket client for rippled with stream subscription support

    Features:
    - Connect to rippled WebSocket
    - Subscribe to multiple streams
    - Route messages to handlers
    - Auto-reconnect on disconnection
    - Health monitoring

    Usage:
        client = XRPLWebSocketClient(url="ws://localhost:6006")
        await client.connect()

        handlers = {
            'ledgerClosed': ledger_handler,
            'serverStatus': server_handler,
            'validationReceived': validations_handler
        }

        await client.listen(handlers)
    """

    def __init__(
        self,
        url: str = "ws://localhost:6006",
        http_url: Optional[str] = None,
        auto_reconnect: bool = True,
        reconnect_delay: int = 5
    ):
        """
        Initialize XRPL WebSocket client

        Args:
            url: rippled WebSocket URL (default: ws://localhost:6006)
            http_url: rippled HTTP admin API URL (optional, for peers command)
            auto_reconnect: Automatically reconnect on disconnection (default: True)
            reconnect_delay: Seconds to wait before reconnecting (default: 5)
        """
        self.url = url
        self.http_url = http_url or "http://localhost:5005"
        self.auto_reconnect = auto_reconnect
        self.reconnect_delay = reconnect_delay

        self._client: Optional[AsyncWebsocketClient] = None
        self._is_connected = False
        self._subscribed_streams: List[str] = []
        self._message_count = 0
        self._last_message_time: Optional[float] = None

        logger.info(f"XRPL WebSocket client initialized: {self.url}")
        logger.info(f"XRPL HTTP API client configured: {self.http_url}")

    async def connect(self):
        """
        Connect to rippled WebSocket

        Returns:
            True if connection successful, False otherwise
        """
        try:
            self._client = AsyncWebsocketClient(self.url)
            await self._client.open()
            self._is_connected = True
            logger.info(f"Connected to rippled WebSocket: {self.url}")
            return True

        except Exception as e:
            logger.error(f"Failed to connect to rippled WebSocket: {e}")
            self._is_connected = False
            return False

    async def disconnect(self):
        """Disconnect from rippled WebSocket"""
        if self._client and self._is_connected:
            await self._client.close()
            self._is_connected = False
            logger.info("Disconnected from rippled WebSocket")

    async def __aenter__(self):
        """Async context manager entry"""
        await self.connect()
        return self

    async def __aexit__(self, exc_type, exc_val, exc_tb):
        """Async context manager exit"""
        await self.disconnect()

    @property
    def is_connected(self) -> bool:
        """Check if client is currently connected"""
        return self._is_connected

    @property
    def message_count(self) -> int:
        """Get total number of messages received"""
        return self._message_count

    @property
    def last_message_time(self) -> Optional[float]:
        """Get timestamp of last received message"""
        return self._last_message_time

    async def subscribe(
        self,
        streams: Optional[List[str]] = None,
        stream_params: Optional[List[StreamParameter]] = None
    ):
        """
        Subscribe to rippled WebSocket streams

        Args:
            streams: List of stream names (string format like "ledger", "server")
            stream_params: List of StreamParameter enums (preferred)

        Example:
            # Using string names
            await client.subscribe(streams=["ledger", "server", "validations"])

            # Using StreamParameter enums (type-safe)
            await client.subscribe(stream_params=[
                StreamParameter.LEDGER,
                StreamParameter.SERVER,
                StreamParameter.VALIDATIONS
            ])
        """
        if not self._client or not self._is_connected:
            raise RuntimeError("Not connected to rippled WebSocket")

        # Convert streams to StreamParameters if needed
        if streams:
            stream_list = streams
        elif stream_params:
            stream_list = stream_params
        else:
            raise ValueError("Must provide either streams or stream_params")

        try:
            # Create subscription request
            subscribe_request = Subscribe(streams=stream_list)

            # Send subscription
            response = await self._client.request(subscribe_request)

            if response.is_successful():
                self._subscribed_streams = stream_list
                logger.info(f"Subscribed to streams: {stream_list}")
            else:
                logger.error(f"Subscription failed: {response}")
                raise RuntimeError(f"Subscription failed: {response.result.get('error')}")

        except Exception as e:
            logger.error(f"Error subscribing to streams: {e}")
            raise

    async def listen(
        self,
        handlers: Dict[str, Callable[[dict], Any]],
        on_error: Optional[Callable[[Exception], None]] = None
    ):
        """
        Listen for WebSocket messages and route to handlers

        Messages are routed based on their 'type' field:
        - 'ledgerClosed' → handlers['ledgerClosed']
        - 'serverStatus' → handlers['serverStatus']
        - 'validationReceived' → handlers['validationReceived']

        Args:
            handlers: Dict mapping message types to async handler functions
            on_error: Optional error callback

        Example:
            handlers = {
                'ledgerClosed': ledger_handler.handle,
                'serverStatus': server_handler.handle,
                'validationReceived': validations_handler.handle
            }

            await client.listen(handlers)
        """
        if not self._client or not self._is_connected:
            raise RuntimeError("Not connected to rippled WebSocket")

        logger.info("Starting to listen for WebSocket messages...")

        try:
            async for message in self._client:
                self._message_count += 1
                self._last_message_time = datetime.now().timestamp()

                # Log message rate (every 100 messages)
                if self._message_count % 100 == 0:
                    logger.debug(f"Received {self._message_count} total messages")

                # Extract message type
                message_type = message.get('type')

                if not message_type:
                    logger.warning(f"Message missing 'type' field: {message}")
                    continue

                # Route to appropriate handler
                handler = handlers.get(message_type)

                if handler:
                    try:
                        # Call handler (async or sync)
                        if asyncio.iscoroutinefunction(handler):
                            await handler(message)
                        else:
                            handler(message)

                    except Exception as e:
                        logger.error(f"Handler error for {message_type}: {e}")
                        if on_error:
                            on_error(e)
                else:
                    # Unhandled message type (debug logging)
                    logger.debug(f"No handler for message type: {message_type}")

        except Exception as e:
            logger.error(f"WebSocket listen error: {e}")
            self._is_connected = False

            if self.auto_reconnect:
                logger.info(f"Reconnecting in {self.reconnect_delay} seconds...")
                await asyncio.sleep(self.reconnect_delay)
                await self.connect()
                await self.subscribe(streams=self._subscribed_streams)
                await self.listen(handlers, on_error)
            else:
                raise

    async def request(self, request_obj: Any) -> Response:
        """
        Send a request to rippled and wait for response

        Args:
            request_obj: xrpl-py request object (e.g., ServerInfo(), Ledger(), etc.)

        Returns:
            Response object from rippled

        Example:
            from xrpl.models.requests import ServerInfo

            response = await client.request(ServerInfo())
            print(response.result['info']['server_state'])
        """
        if not self._client or not self._is_connected:
            raise RuntimeError("Not connected to rippled WebSocket")

        try:
            response = await self._client.request(request_obj)
            return response

        except Exception as e:
            logger.error(f"Request error: {e}")
            raise

    async def health_check(self) -> bool:
        """
        Check if connection to rippled is healthy

        Returns:
            True if connected and responsive, False otherwise
        """
        if not self._is_connected:
            return False

        try:
            from xrpl.models.requests import Ping

            response = await self.request(Ping())
            return response.is_successful()

        except Exception as e:
            logger.error(f"Health check failed: {e}")
            return False

    async def get_server_info(self) -> Optional[dict]:
        """
        Get server info from rippled

        Returns:
            Server info dict or None on error
        """
        try:
            from xrpl.models.requests import ServerInfo

            response = await self.request(ServerInfo())

            if response.is_successful():
                return response.result.get('info', {})
            else:
                logger.error(f"server_info request failed: {response}")
                return None

        except Exception as e:
            logger.error(f"Error getting server info: {e}")
            return None

    async def get_server_state(self) -> Optional[dict]:
        """
        Get server state from rippled (via WebSocket)

        This returns more accurate real-time state information including "proposing" state,
        whereas server_info HTTP endpoint may return "full" even when proposing.

        Returns:
            Server state dict or None on error
        """
        try:
            from xrpl.models.requests import GenericRequest

            response = await self.request(GenericRequest(command="server_state"))

            if response.is_successful():
                return response.result.get('state', {})
            else:
                logger.error(f"server_state request failed: {response}")
                return None

        except Exception as e:
            logger.error(f"Error getting server state: {e}")
            return None

    async def get_peers(self) -> Optional[List[dict]]:
        """
        Get peer list from rippled using HTTP admin API

        Note: Uses HTTP instead of WebSocket due to WebSocket admin auth issues.
        The HTTP admin API properly authenticates admin commands, while WebSocket
        may reject the 'peers' command even with correct admin network configuration.

        Returns:
            List of peer dicts or None on error
        """
        try:
            async with httpx.AsyncClient() as client:
                response = await client.post(
                    self.http_url,
                    json={"method": "peers", "params": [{}]},
                    headers={"Content-Type": "application/json"},
                    timeout=10.0
                )

                if response.status_code == 200:
                    data = response.json()
                    if data.get('result', {}).get('status') == 'success':
                        return data['result'].get('peers', [])
                    else:
                        logger.error(f"peers request failed: {data}")
                        return None
                else:
                    logger.error(f"HTTP error getting peers: {response.status_code}")
                    return None

        except Exception as e:
            logger.error(f"Error getting peers via HTTP: {e}")
            return None

    def __repr__(self) -> str:
        status = "connected" if self._is_connected else "disconnected"
        return (
            f"XRPLWebSocketClient(url={self.url}, status={status}, "
            f"messages={self._message_count}, streams={self._subscribed_streams})"
        )
