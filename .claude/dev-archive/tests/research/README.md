# xrpl-py Validation Tests

These test scripts were used to validate xrpl-py capabilities for v3.0 implementation.

## Test Scripts

### test_xrpl_py.py
Tests module availability and imports:
- AsyncWebsocketClient
- AsyncJsonRpcClient
- Subscribe, ServerInfo, ServerState models
- StreamParameter enum
- Response models

### test_subscribe_model.py
Tests Subscribe request model usage:
- Creating Subscribe requests with multiple streams
- StreamParameter serialization
- JSON format validation

### test_v3_requests.py
Comprehensive test of all v3.0 required requests:
- WebSocket Subscribe with 5 streams
- HTTP ServerInfo request
- HTTP Peers request (via GenericRequest)
- HTTP ServerState request

### test_request_methods.py
Lists all available RequestMethod enum values

## Running Tests

```bash
# Activate virtual environment
source .venv/bin/activate

# Run individual tests
python test_xrpl_py.py
python test_subscribe_model.py
python test_v3_requests.py

# Or run all tests
python test_xrpl_py.py && \
python test_subscribe_model.py && \
python test_v3_requests.py
```

## Results

All tests pass successfully with xrpl-py v4.3.0 ✅

See `docs/XRPL_PY_VALIDATION_SUMMARY.md` for complete validation results.
