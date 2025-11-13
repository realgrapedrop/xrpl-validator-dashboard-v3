#!/usr/bin/env python3
"""Debug ledger age calculation"""
import asyncio
import time
from xrpl.asyncio.clients import AsyncWebsocketClient
from xrpl.models.requests import Subscribe

RIPPLE_EPOCH_OFFSET = 946684800

async def debug_ledger():
    client = AsyncWebsocketClient("ws://localhost:6006")
    await client.open()

    # Subscribe to ledger stream
    await client.request(Subscribe(streams=["ledger"]))

    print("Listening for ledger events (will show 5 ledgers)...\n")
    count = 0

    async for message in client:
        if message.get('type') == 'ledgerClosed':
            count += 1

            ledger_time_ripple = message.get('ledger_time')
            ledger_index = message.get('ledger_index')

            current_time = time.time()
            ledger_time_unix = ledger_time_ripple + RIPPLE_EPOCH_OFFSET
            ledger_age = current_time - ledger_time_unix

            print(f"Ledger #{ledger_index}")
            print(f"  ledger_time (Ripple epoch): {ledger_time_ripple}")
            print(f"  ledger_time (Unix epoch):   {ledger_time_unix}")
            print(f"  current_time (Unix epoch):  {current_time}")
            print(f"  Calculated age:             {ledger_age:.2f} seconds")
            print()

            if count >= 5:
                break

    await client.close()

if __name__ == "__main__":
    asyncio.run(debug_ledger())
