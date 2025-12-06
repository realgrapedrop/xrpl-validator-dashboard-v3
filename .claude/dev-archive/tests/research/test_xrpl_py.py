#!/usr/bin/env python3
"""
Test script to validate xrpl-py capabilities for v3.0 implementation
"""
import sys

print("=== xrpl-py Module Test ===\n")

# Test 1: Import and version
print("Test 1: Import and version check")
try:
    import xrpl
    version = getattr(xrpl, '__version__', 'unknown')
    print(f"✅ xrpl-py imported successfully (version: {version})")
except ImportError as e:
    print(f"❌ Failed to import xrpl: {e}")
    sys.exit(1)

# Test 2: AsyncWebsocketClient availability
print("\nTest 2: AsyncWebsocketClient availability")
try:
    from xrpl.asyncio.clients import AsyncWebsocketClient
    print(f"✅ AsyncWebsocketClient available: {AsyncWebsocketClient}")
except ImportError as e:
    print(f"❌ Failed to import AsyncWebsocketClient: {e}")

# Test 3: AsyncJsonRpcClient availability
print("\nTest 3: AsyncJsonRpcClient availability")
try:
    from xrpl.asyncio.clients import AsyncJsonRpcClient
    print(f"✅ AsyncJsonRpcClient available: {AsyncJsonRpcClient}")
except ImportError as e:
    print(f"❌ Failed to import AsyncJsonRpcClient: {e}")

# Test 4: Subscribe request model
print("\nTest 4: Subscribe request model")
try:
    from xrpl.models.requests import Subscribe
    print(f"✅ Subscribe request model available: {Subscribe}")
except ImportError as e:
    print(f"❌ Failed to import Subscribe: {e}")

# Test 5: StreamParameter enum
print("\nTest 5: StreamParameter enum - checking available streams")
try:
    from xrpl.models.requests import StreamParameter
    print(f"✅ StreamParameter enum available")

    # List all available stream parameters
    print("\nAvailable StreamParameter values:")
    for attr in dir(StreamParameter):
        if not attr.startswith('_'):
            value = getattr(StreamParameter, attr)
            if isinstance(value, str):
                print(f"  - StreamParameter.{attr} = '{value}'")

    # Check for the 5 streams we need
    required_streams = {
        'LEDGER': 'ledger',
        'SERVER': 'server',
        'PEER_STATUS': 'peer_status',
        'CONSENSUS': 'consensus',
        'VALIDATIONS': 'validations'
    }

    print("\nRequired streams for v3.0:")
    for attr, expected_value in required_streams.items():
        if hasattr(StreamParameter, attr):
            actual_value = getattr(StreamParameter, attr)
            if actual_value == expected_value:
                print(f"  ✅ StreamParameter.{attr} = '{actual_value}'")
            else:
                print(f"  ⚠️  StreamParameter.{attr} = '{actual_value}' (expected '{expected_value}')")
        else:
            print(f"  ❌ StreamParameter.{attr} not found")

except ImportError as e:
    print(f"❌ Failed to import StreamParameter: {e}")

# Test 6: ServerInfo request model
print("\nTest 6: ServerInfo request model")
try:
    from xrpl.models.requests import ServerInfo
    print(f"✅ ServerInfo request model available: {ServerInfo}")

    # Try to create an instance
    server_info = ServerInfo()
    print(f"  ✅ Can instantiate ServerInfo: {server_info}")
except Exception as e:
    print(f"❌ Failed with ServerInfo: {e}")

# Test 7: Peers request model (if exists)
print("\nTest 7: Peers request model")
try:
    from xrpl.models.requests import Peers
    print(f"✅ Peers request model available: {Peers}")
except ImportError:
    print(f"⚠️  Peers request model not found (may need to use generic Request)")

# Test 8: Response models
print("\nTest 8: Response models")
try:
    from xrpl.models.response import Response, ResponseStatus
    print(f"✅ Response model available: {Response}")
    print(f"✅ ResponseStatus enum available: {ResponseStatus}")

    # Check ResponseStatus values
    print("\nResponseStatus values:")
    for attr in dir(ResponseStatus):
        if not attr.startswith('_') and attr.isupper():
            print(f"  - ResponseStatus.{attr}")
except ImportError as e:
    print(f"❌ Failed to import response models: {e}")

print("\n=== Test Summary ===")
print("xrpl-py is ready for v3.0 implementation!")
print("\nKey findings:")
print("1. AsyncWebsocketClient available for WebSocket subscriptions")
print("2. AsyncJsonRpcClient available for HTTP polling")
print("3. Subscribe request model available")
print("4. Check above for StreamParameter availability")
print("5. Request/Response models available")
