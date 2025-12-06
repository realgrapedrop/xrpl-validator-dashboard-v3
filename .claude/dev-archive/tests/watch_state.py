#!/usr/bin/env python3
"""Watch state changes in real-time"""
import urllib.request
import json
import time

STATE_NAMES = {
    0: 'disconnected',
    1: 'connected',
    2: 'syncing',
    3: 'tracking',
    4: 'full',
    5: 'validating',
    6: 'proposing'
}

print("Watching state for 30 seconds (polling every 1s)...")
print("=" * 60)

for i in range(1, 31):
    try:
        with urllib.request.urlopen("http://localhost:8428/api/v1/query?query=xrpl_validator_state_value") as response:
            data = json.loads(response.read())

        if data['data']['result']:
            value = int(data['data']['result'][0]['value'][1])
            state_name = STATE_NAMES.get(value, 'unknown')
            print(f"{i:2d}. State: {value} ({state_name})")
        else:
            print(f"{i:2d}. No data")
    except Exception as e:
        print(f"{i:2d}. Error: {e}")

    time.sleep(1)

print("=" * 60)
print("Done!")
