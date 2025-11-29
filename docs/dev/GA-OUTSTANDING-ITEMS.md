# GA Outstanding Items

Pre-release checklist for v3.0 General Availability.

## Completed

- [x] WebSocket and HTTP RPC stability fixes (auto-reconnect)
- [x] Burn-in test (running since Nov 10, rock solid)
- [x] Performance verified (2.9% CPU, 51MB collector, 100% agreement)

## Remaining Tests

### Install/Uninstall (Local)
- [ ] Clean install on fresh Ubuntu system
- [ ] Uninstall and verify clean removal
- [ ] Re-install to confirm no leftover state issues

### Notifications
- [ ] Email alerts (SMTP configuration and delivery)
- [ ] Webhook alerts (Discord/Slack/custom)

### OCI Compute Validation
- [ ] Deploy full stack to OCI compute instance
- [ ] Container restart recovery test (kill collector mid-operation)
- [ ] rippled restart detection (verify counters persist)
- [ ] Metrics accuracy check vs XRPL explorer
- [ ] 24-48hr stability test on clean environment

### Documentation Cleanup
- [ ] Run `prepare-ga-release.sh`
- [ ] Verify no dev artifacts or absolute paths remain
- [ ] Final README review

## Notes

- Multi-validator support deferred to v3.1
- Formal pytest suite is roadmap item, not blocking GA
- Non-Ubuntu platforms documented as unsupported
