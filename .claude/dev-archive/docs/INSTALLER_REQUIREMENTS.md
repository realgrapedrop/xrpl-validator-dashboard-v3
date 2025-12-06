# Automated Installer Requirements & Features

**Document Purpose:** Specification for the automated installation script (`scripts/install.sh`)

**Priority:** Task #5 in TASKS.md

---

## System Requirements Checking

The automated installer **MUST** check system requirements before proceeding with installation.

### Requirements to Check

#### 1. CPU Cores
```bash
# Command to check
nproc

# Thresholds
Minimum: 2 cores
Recommended: 4+ cores
```

**If below minimum:**
```
⚠️ WARNING: Your system has X CPU cores
Minimum required: 2 cores
Recommended: 4+ cores

The monitoring stack uses ~3% CPU, but additional cores provide headroom
for the rippled validator and system operations.

See: README.md "Resource Requirements" section for details.

Continue installation anyway? [y/N]
```

#### 2. Available RAM
```bash
# Command to check
free -g | awk '/^Mem:/{print $7}'  # Available memory in GB

# Thresholds
Minimum: 2 GB free
Recommended: 4+ GB free
```

**If below minimum:**
```
⚠️ WARNING: Your system has X GB of available RAM
Minimum required: 2 GB free
Recommended: 4+ GB free

The monitoring stack uses ~700 MB, but you need headroom for:
- rippled validator (up to 16-32 GB)
- System operations
- Memory buffers and cache

See: README.md "Resource Requirements" section for details.

Continue installation anyway? [y/N]
```

#### 3. Available Disk Space
```bash
# Command to check (current directory)
df -BG . | awk 'NR==2{print $4}' | tr -d 'G'

# Thresholds
Minimum: 500 MB (0.5 GB)
Recommended: 5+ GB
```

**If below minimum:**
```
⚠️ WARNING: Your system has X GB of available disk space
Minimum required: 500 MB
Recommended: 5+ GB

Disk usage breakdown:
- Docker images: ~200 MB
- VictoriaMetrics data (30d): ~43 MB/month
- Grafana database: ~50 MB
- Logs and backups: ~100 MB

Growth rate: ~43 MB per month (30-day retention)
90-day retention: ~129 MB
1-year retention: ~516 MB

See: README.md "Resource Requirements" section for details.

Continue installation anyway? [y/N]
```

#### 4. Operating System
```bash
# Command to check
lsb_release -a 2>/dev/null | grep -E "Ubuntu|Debian"
cat /etc/os-release | grep -E "Ubuntu|Debian"

# Supported
Ubuntu 20.04 LTS (Focal)
Ubuntu 22.04 LTS (Jammy) - Recommended
Ubuntu 24.04 LTS (Noble) - Best
Debian 11 (Bullseye)
Debian 12 (Bookworm)
```

**If unsupported OS:**
```
⚠️ WARNING: Unsupported operating system detected
Detected: X
Supported: Ubuntu 20.04+, 22.04+, 24.04 (recommended), Debian 11, 12

The installation may not work correctly on your OS.
Docker and Docker Compose compatibility may vary.

See: README.md "Resource Requirements" section for details.

Continue installation anyway? [y/N]
```

### Requirements Check Summary

After all checks, display summary:

```
==================================================
    SYSTEM REQUIREMENTS CHECK
==================================================

✅ CPU Cores:    X cores (minimum: 2, recommended: 4+)
✅ RAM:          X GB free (minimum: 2GB, recommended: 4GB+)
✅ Disk Space:   X GB free (minimum: 0.5GB, recommended: 5GB+)
✅ OS:           Ubuntu 24.04 LTS (supported)

All requirements met! Ready to proceed with installation.

==================================================
```

Or if warnings:

```
==================================================
    SYSTEM REQUIREMENTS CHECK
==================================================

⚠️  CPU Cores:    1 core (minimum: 2, recommended: 4+)
✅ RAM:          8 GB free (minimum: 2GB, recommended: 4GB+)
✅ Disk Space:   20 GB free (minimum: 0.5GB, recommended: 5GB+)
✅ OS:           Ubuntu 24.04 LTS (supported)

⚠️  WARNING: 1 requirement below minimum threshold

See README.md "Resource Requirements" for details:
https://github.com/YOUR_USERNAME/xrpl-validator-dashboard#-resource-requirements

Continue installation anyway? [y/N]
==================================================
```

---

## Optimized Configuration Verification

The installer **MUST** verify that `docker-compose.yml` contains the optimized default settings.

### Settings to Verify

#### VictoriaMetrics Configuration

**File:** `docker-compose.yml`

**Required settings:**
```yaml
victoria-metrics:
  command:
    - '--memory.allowedBytes=512MB'
    - '--search.maxMemoryPerQuery=100MB'
    - '--storage.cacheSizeIndexDBIndexBlocks=64MB'
    - '--storage.cacheSizeIndexDBDataBlocks=64MB'
    - '--storage.cacheSizeStorageTSID=64MB'
```

**Verification check:**
```bash
# Check if docker-compose.yml has optimized settings
grep -q "memory.allowedBytes=512MB" docker-compose.yml
grep -q "cacheSizeIndexDBIndexBlocks=64MB" docker-compose.yml
grep -q "cacheSizeIndexDBDataBlocks=64MB" docker-compose.yml
grep -q "cacheSizeStorageTSID=64MB" docker-compose.yml
```

**If verification fails:**
```
⚠️  ERROR: docker-compose.yml does not contain optimized VictoriaMetrics settings

Expected configuration:
  --memory.allowedBytes=512MB
  --storage.cacheSizeIndexDBIndexBlocks=64MB
  --storage.cacheSizeIndexDBDataBlocks=64MB
  --storage.cacheSizeStorageTSID=64MB

These settings provide:
  - 98.6% cache hit rate
  - 88% CPU reduction
  - 5ms average query time

See: docs/PERFORMANCE_REPORT.md for analysis

Installation cannot proceed with suboptimal configuration.
Please restore docker-compose.yml from the repository.
```

#### Grafana Resource Limits

**Required settings:**
```yaml
grafana:
  cpus: "2.0"
  mem_limit: "1g"
```

**Verification check:**
```bash
grep -A 2 "grafana:" docker-compose.yml | grep -q 'cpus: "2.0"'
grep -A 2 "grafana:" docker-compose.yml | grep -q 'mem_limit: "1g"'
```

---

## Installation Flow

### Pre-Installation Phase

1. **Display welcome banner**
   ```
   ╔═══════════════════════════════════════════════════════════╗
   ║                                                           ║
   ║     XRPL Validator Dashboard v3.0 Installer               ║
   ║     "XRPL Monitor" 🛡️                                     ║
   ║                                                           ║
   ║     Real-time monitoring for XRPL validator nodes         ║
   ║                                                           ║
   ╚═══════════════════════════════════════════════════════════╝
   ```

2. **Run system requirements check**
   - Check CPU, RAM, Disk, OS
   - Display warnings if requirements not met
   - Link to README.md resource requirements
   - Ask user to continue if warnings

3. **Verify optimized configuration**
   - Check docker-compose.yml settings
   - Abort if configuration is not optimized

4. **Detect existing installations**
   - Check if Docker installed
   - Check if Docker Compose installed
   - Check if monitoring containers already running

### Installation Phase

5. **Install missing dependencies**
   - Prompt to install Docker (if missing)
   - Prompt to install Docker Compose (if missing)

6. **Detect rippled**
   - Check if rippled is running (Docker or native)
   - Auto-detect connection URLs
   - Test connectivity

7. **Configure environment**
   - Interactive `.env` wizard
   - Validate database paths
   - Test rippled WebSocket and HTTP

8. **Deploy stack**
   - Pull Docker images
   - Start containers
   - Verify metrics collection

9. **Display success message**
   ```
   ╔═══════════════════════════════════════════════════════════╗
   ║                                                           ║
   ║     ✅ Installation Complete!                             ║
   ║                                                           ║
   ║     Grafana:          http://localhost:3003               ║
   ║     VictoriaMetrics:  http://localhost:8428               ║
   ║                                                           ║
   ║     Default credentials:                                  ║
   ║     Username: admin                                       ║
   ║     Password: admin                                       ║
   ║                                                           ║
   ║     Next steps:                                           ║
   ║     1. Change default password                            ║
   ║     2. Review dashboard metrics                           ║
   ║     3. Configure email alerts (optional)                  ║
   ║                                                           ║
   ║     Documentation: docs/FULL_INSTALL_GUIDE.md             ║
   ║                                                           ║
   ╚═══════════════════════════════════════════════════════════╝
   ```

---

## Error Handling

### Insufficient Resources

**Behavior:** Warn but allow user to continue

**Rationale:** User might know better (e.g., system has swap, or they're testing)

### Missing Docker/Docker Compose

**Behavior:** Offer to install automatically

**Prompt:**
```
Docker is not installed on this system.

Would you like to install Docker automatically? [Y/n]

If yes: Installation will run 'curl -fsSL https://get.docker.com | sh'
If no:  Installation will abort. Install Docker manually first.
```

### Optimized Configuration Not Found

**Behavior:** Abort installation

**Rationale:** Installing with suboptimal settings would harm user experience

**Error message:**
```
❌ ERROR: docker-compose.yml is missing optimized configuration

The default docker-compose.yml contains production-tested settings
that provide exceptional performance:

  - 98.6% cache hit rate
  - 88% CPU reduction compared to baseline
  - 5ms average query response time

Please restore docker-compose.yml from the repository or re-download.

See: docs/PERFORMANCE_REPORT.md for detailed analysis
```

### rippled Not Detected

**Behavior:** Warn and prompt for manual configuration

**Prompt:**
```
⚠️  rippled not detected on this system

The XRPL Validator Dashboard requires a running rippled instance.

Options:
1. Install rippled first (see: https://xrpl.org/install-rippled.html)
2. Configure connection to remote rippled (advanced)
3. Continue anyway (monitoring stack will start but show no data)

Select an option [1-3]:
```

---

## Testing Requirements

The installer script must be tested on:

1. ✅ Fresh Ubuntu 24.04 LTS (priority)
2. ✅ Fresh Ubuntu 22.04 LTS
3. ⚠️  Ubuntu 20.04 LTS (if time permits)
4. ✅ System with Docker already installed
5. ✅ System with rippled already running
6. ✅ System below minimum requirements (1 CPU core, 1GB RAM)
7. ✅ System with sufficient resources (4+ cores, 8GB+ RAM)

### Test Scenarios

#### Scenario 1: Ideal System (Ubuntu 24.04, 4 cores, 8GB RAM, Docker not installed)
```
Expected:
- All requirements checks pass
- Offers to install Docker
- Detects rippled (if running)
- Completes installation successfully
- Displays success message
```

#### Scenario 2: Minimal System (Ubuntu 22.04, 2 cores, 2GB RAM, no Docker)
```
Expected:
- All requirements checks pass (at minimum thresholds)
- Warns about being at minimum specs
- Offers to install Docker
- Completes installation successfully
```

#### Scenario 3: Below Minimum (Ubuntu 20.04, 1 core, 1GB RAM)
```
Expected:
- CPU check fails (1 < 2 cores)
- RAM check fails (1 < 2 GB)
- Displays warnings with README link
- Prompts user to continue anyway
- If user continues: Completes installation
```

#### Scenario 4: Modified docker-compose.yml (non-optimized settings)
```
Expected:
- Configuration verification fails
- Installation aborts with error message
- Points user to docs/PERFORMANCE_REPORT.md
- Instructs to restore docker-compose.yml
```

---

## Documentation Links

When requirements are not met, installer should display:

```
For detailed resource requirements and recommendations, see:
https://github.com/YOUR_USERNAME/xrpl-validator-dashboard#-resource-requirements

For performance analysis and optimization details, see:
docs/PERFORMANCE_REPORT.md
```

---

## Implementation Priority

1. **HIGH PRIORITY**
   - System requirements checking (CPU, RAM, Disk, OS)
   - Optimized configuration verification
   - User warnings and confirmation prompts

2. **MEDIUM PRIORITY**
   - Docker/Docker Compose auto-installation
   - rippled detection and connectivity testing
   - Interactive `.env` configuration

3. **LOW PRIORITY**
   - Color-coded output
   - Progress indicators
   - Dry-run mode

---

**Last Updated:** 2025-11-14
**Related Documents:**
- `docs/TASKS.md` - Task #5
- `docs/PERFORMANCE_REPORT.md` - Optimization details
- `README.md` - Resource requirements section
