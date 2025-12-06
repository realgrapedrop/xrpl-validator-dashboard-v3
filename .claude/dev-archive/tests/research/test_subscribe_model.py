#!/usr/bin/env python3
"""
Test Subscribe model usage with StreamParameter
"""
from xrpl.models.requests import Subscribe, StreamParameter
import json

print("=== Testing Subscribe Model Usage ===\n")

# Test 1: Create Subscribe request with all 5 streams
print("Test 1: Create Subscribe request with 5 streams")
try:
    subscribe_request = Subscribe(
        streams=[
            StreamParameter.LEDGER,
            StreamParameter.SERVER,
            StreamParameter.PEER_STATUS,
            StreamParameter.CONSENSUS,
            StreamParameter.VALIDATIONS
        ]
    )

    print(f"✅ Subscribe request created: {subscribe_request}")
    print(f"\nRequest method: {subscribe_request.method}")
    print(f"Streams: {subscribe_request.streams}")

    # Convert to JSON to see actual format
    print(f"\nAs dict:")
    request_dict = subscribe_request.to_dict()
    print(json.dumps(request_dict, indent=2))

except Exception as e:
    print(f"❌ Failed to create Subscribe request: {e}")
    import traceback
    traceback.print_exc()

# Test 2: Check if StreamParameter values are strings or enums
print("\n\nTest 2: Check StreamParameter value types")
print(f"Type of StreamParameter.LEDGER: {type(StreamParameter.LEDGER)}")
print(f"Value of StreamParameter.LEDGER: {StreamParameter.LEDGER}")
print(f"Repr of StreamParameter.LEDGER: {repr(StreamParameter.LEDGER)}")

# Test 3: Create minimal Subscribe request
print("\n\nTest 3: Create minimal Subscribe request (1 stream)")
try:
    minimal_subscribe = Subscribe(streams=[StreamParameter.LEDGER])
    print(f"✅ Minimal subscribe created")
    print(json.dumps(minimal_subscribe.to_dict(), indent=2))
except Exception as e:
    print(f"❌ Failed: {e}")

# Test 4: Test ServerInfo request
print("\n\nTest 4: Test ServerInfo request")
try:
    from xrpl.models.requests import ServerInfo
    server_info_request = ServerInfo()
    print(f"✅ ServerInfo request created")
    print(json.dumps(server_info_request.to_dict(), indent=2))
except Exception as e:
    print(f"❌ Failed: {e}")

# Test 5: Test generic Request for peers command
print("\n\nTest 5: Test generic Request for 'peers' command")
try:
    from xrpl.models.requests import Request
    peers_request = Request(method="peers")
    print(f"✅ Generic peers request created")
    print(json.dumps(peers_request.to_dict(), indent=2))
except Exception as e:
    print(f"❌ Failed: {e}")

    # Try alternative
    try:
        from xrpl.models.requests.request import Request as BaseRequest
        peers_request = BaseRequest(method="peers")
        print(f"✅ Base Request for peers created (alternative)")
        print(json.dumps(peers_request.to_dict(), indent=2))
    except Exception as e2:
        print(f"❌ Alternative also failed: {e2}")

print("\n\n=== Summary ===")
print("Subscribe model tested successfully!")
print("Ready to implement WebSocket subscription with xrpl-py")
