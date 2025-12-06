#!/usr/bin/env python3
"""
Test available request methods and alternatives for 'peers' command
"""
from xrpl.models.requests import RequestMethod
import json

print("=== Available RequestMethod Enum Values ===\n")

# List all available request methods
available_methods = []
for method in RequestMethod:
    available_methods.append(method.value)
    print(f"  - {method.value}")

print(f"\nTotal: {len(available_methods)} methods")

# Check if peers is available
print(f"\n'peers' in RequestMethod: {'peers' in available_methods}")
print(f"'server_info' in RequestMethod: {'server_info' in available_methods}")
print(f"'server_state' in RequestMethod: {'server_state' in available_methods}")

# Test: Can we use client.request() with raw dict?
print("\n\n=== Testing Raw Dict Request (for 'peers' workaround) ===")
print("We may need to pass raw dict to client.request() for unsupported commands like 'peers'")
print("\nExample raw request dict:")
peers_dict = {
    "method": "peers",
    "params": [{}]
}
print(json.dumps(peers_dict, indent=2))

print("\n\nNote: During actual implementation, we'll test if AsyncJsonRpcClient")
print("accepts raw dict or only typed Request objects.")
print("If it requires typed objects, we may need to:")
print("1. Submit PR to xrpl-py to add 'peers' command")
print("2. Use raw HTTP for 'peers' command")
print("3. Or find alternative way to get peer metrics")
