# GA Outstanding Items

Pre-release checklist for v3.0 General Availability.

## Completed

- [x] WebSocket and HTTP RPC stability fixes (auto-reconnect)
- [x] Burn-in test (running since Nov 10, rock solid)
- [x] Performance verified (2.9% CPU, 51MB collector, 100% agreement)

### Install/Uninstall (Dec 4, 2025 - OCI Compute)
- [x] Clean install on fresh Ubuntu system
- [x] Uninstall and verify clean removal
- [x] Re-install to confirm no leftover state issues

### Notifications (Dec 4, 2025)
- [x] Email alerts (SMTP configuration and delivery) - Gmail via manage.sh tested
- [x] Webhook alerts tested with Pipedream - documentation updated with tutorial

### OCI Compute Validation (Dec 4, 2025)
- [x] Deploy full stack to OCI compute instance
- [x] Container restart recovery test (Autoheal + stack restarts verified)
- [x] rippled restart detection (Docker rippled tested, counters persist)
- [x] 24-48hr stability test on clean environment (user confirmed)

### Dashboard Polish (Dec 4, 2025)
- [x] Panel thresholds fixed (red when waiting, green with data)
- [x] WebSocket panel coloring (white label + red/green status)
- [x] Data Collection panel format corrected (shows "Data Collection: Waiting/Stale/Active")
- [x] Personal email removed from contact-points.yaml

### Installer Improvements (Dec 4, 2025)
- [x] Docker volume path auto-detection for rippled database metrics
- [x] Ledger DB and NuDB panels work with Docker rippled

## Remaining Items

### Documentation Cleanup
- [ ] Run `prepare-ga-release.sh`
- [ ] Verify no dev artifacts or absolute paths remain
- [ ] Final README review

## Notes

- Multi-validator support deferred to v3.1
- Formal pytest suite is roadmap item, not blocking GA
- Non-Ubuntu platforms documented as unsupported
- Webhook alerts tested with Pipedream (free) - ALERTS.md includes tutorial
