#!/usr/bin/env python3
"""Quick test to see validation message structure"""
import asyncio
import json
from xrpl.asyncio.clients import AsyncWebsocketClient
from xrpl.models.requests import Subscribe

async def test():
    client = AsyncWebsocketClient("ws://localhost:6006")
    await client.open()
    print("Connected")

    subscribe_request = Subscribe(streams=["validations"])
    await client.request(subscribe_request)
    print("Subscribed to validations\n")

    # Print first 3 validation messages
    count = 0
    async for message in client:
        if message.get('type') == 'validationReceived':
            count += 1
            print(f"=== Validation #{count} ===")
            print(json.dumps(message, indent=2))
            print()

            if count >= 3:
                break

    await client.close()

if __name__ == "__main__":
    asyncio.run(test())
