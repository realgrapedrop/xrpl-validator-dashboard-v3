#!/usr/bin/env python3
"""Test WebSocket server_state query"""
import asyncio
from xrpl.asyncio.clients import AsyncWebsocketClient
from xrpl.models.requests import GenericRequest

async def test():
    client = AsyncWebsocketClient("ws://localhost:6006")
    await client.open()

    response = await client.request(GenericRequest(command="server_state"))

    if response.is_successful():
        state = response.result.get('state', {})
        server_state = state.get('server_state', 'unknown')
        print(f"WebSocket server_state: {server_state}")
    else:
        print(f"Request failed: {response}")

    await client.close()

if __name__ == "__main__":
    asyncio.run(test())
