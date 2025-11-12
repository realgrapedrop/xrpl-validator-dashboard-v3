#!/usr/bin/env python3
"""Search for specific validator key in validation stream"""
import asyncio
from xrpl.asyncio.clients import AsyncWebsocketClient
from xrpl.models.requests import Subscribe

TARGET_KEY = "nHB6bPcp9jk8QbUZiGXoonERK9rcDvjZUJAoFsGVCs2ZgUdCtnSV"

async def test():
    client = AsyncWebsocketClient("ws://localhost:6006")
    await client.open()
    print("Connected, searching for your validator key...")

    subscribe_request = Subscribe(streams=["validations"])
    await client.request(subscribe_request)

    count = 0
    found = False
    async for message in client:
        if message.get('type') == 'validationReceived':
            count += 1

            # Check all key fields
            validation_key = message.get('validation_public_key', '')
            master_key = message.get('master_key', '')

            if TARGET_KEY in [validation_key, master_key]:
                print(f"\n✓ FOUND after {count} validations!")
                print(f"Validation key: {validation_key}")
                print(f"Master key: {master_key}")
                print(f"Ledger: {message.get('ledger_index')}")
                found = True
                break

            if count % 100 == 0:
                print(f"Checked {count} validations...")

            if count >= 500:
                print(f"\nNot found in {count} validations")
                print("Showing sample keys from last message:")
                print(f"  validation_public_key: {validation_key}")
                print(f"  master_key: {master_key}")
                break

    await client.close()
    return found

if __name__ == "__main__":
    found = asyncio.run(test())
    if not found:
        print("\n⚠️  Your validator key was not found in the validation stream.")
        print("This could mean:")
        print("  1. The validator is not currently proposing")
        print("  2. The key in .env doesn't match the actual validator key")
        print("  3. The validator is configured but not running")
