#!/usr/bin/env python3
"""Debug validation stream - show sample validation keys"""
import asyncio
import json

async def test():
    # Use websockets library instead of xrpl-py
    import websockets

    uri = "ws://localhost:6006"

    async with websockets.connect(uri) as websocket:
        # Subscribe to validations stream
        subscribe_msg = {
            "command": "subscribe",
            "streams": ["validations"]
        }
        await websocket.send(json.dumps(subscribe_msg))

        # Wait for subscription response
        response = await websocket.recv()
        print("Subscribed:", json.loads(response).get('status'))

        print("\nWaiting for validations... (showing first 5)")
        print("=" * 80)

        count = 0
        seen_keys = set()

        async for message in websocket:
            data = json.loads(message)

            if data.get('type') == 'validationReceived':
                count += 1

                val_key = data.get('validation_public_key', '')
                master_key = data.get('master_key', '')
                ledger_index = data.get('ledger_index', 0)

                # Track unique keys
                if master_key:
                    seen_keys.add(master_key)

                if count <= 5:
                    print(f"\nValidation #{count}:")
                    print(f"  Ledger: {ledger_index}")
                    print(f"  validation_public_key: {val_key}")
                    print(f"  master_key: {master_key}")

                if count >= 100:
                    print(f"\n{'=' * 80}")
                    print(f"Processed {count} validations")
                    print(f"Unique master keys seen: {len(seen_keys)}")
                    print(f"\nSearching for: nHB6bPcp9jk8QbUZiGXoonERK9rcDvjZUJAoFsGVCs2ZgUdCtnSV")

                    target = "nHB6bPcp9jk8QbUZiGXoonERK9rcDvjZUJAoFsGVCs2ZgUdCtnSV"
                    if target in seen_keys:
                        print("✓ FOUND in validation stream!")
                    else:
                        print("✗ NOT FOUND in validation stream")
                        print("\nSample master keys seen:")
                        for i, key in enumerate(list(seen_keys)[:10]):
                            print(f"  {i+1}. {key}")
                    break

if __name__ == "__main__":
    asyncio.run(test())
