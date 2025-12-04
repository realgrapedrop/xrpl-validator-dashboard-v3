# Docker Installation Guide for Ubuntu

**XRPL Monitor v3.0** - Complete Docker installation and troubleshooting guide

---

## Overview

XRPL Monitor requires Docker and Docker Compose. This guide covers:
- Official Docker installation for Ubuntu 20.04+
- Common installation issues and fixes
- Pre-installation conflict detection
- Post-installation verification

**Note:** Docker Compose is auto-installed by the XRPL Monitor installer on Ubuntu systems. This guide focuses on Docker Engine installation.

---

## Prerequisites

Before installing Docker:

1. **Ubuntu 20.04 LTS or later** (required)
2. **64-bit system** with kernel 3.10+
3. **Sudo privileges** on your system
4. **Internet connectivity** to download packages

Check your Ubuntu version:
```bash
lsb_release -a
```

---

## Quick Installation (Official Method)

### Step 1: Remove Conflicting Packages

Old Docker packages can cause conflicts. Remove them first:

```bash
for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
    sudo apt-get remove $pkg 2>/dev/null
done
```

**Note:** This preserves your existing Docker images/containers in `/var/lib/docker/`.

### Step 2: Set Up Docker Repository

Add Docker's official GPG key and repository:

```bash
# Update package index
sudo apt-get update

# Install prerequisites
sudo apt-get install -y ca-certificates curl

# Create keyrings directory
sudo install -m 0755 -d /etc/apt/keyrings

# Download Docker's GPG key
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc

# Set permissions on GPG key
sudo chmod a+r /etc/apt/keyrings/docker.asc

# Add Docker repository
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$UBUNTU_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Update package index again
sudo apt-get update
```

### Step 3: Install Docker Engine

```bash
sudo apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin
```

### Step 4: Verify Installation

```bash
# Check Docker version
docker --version

# Check Docker service status
sudo systemctl status docker

# Run test container
sudo docker run hello-world
```

If you see "Hello from Docker!", installation succeeded!

### Step 5: Post-Installation Setup (Recommended)

Allow running Docker without `sudo`:

```bash
# Add your user to docker group
sudo usermod -aG docker $USER

# Apply group membership (or log out and back in)
newgrp docker

# Test without sudo
docker run hello-world
```

**Important:** Log out and back in for group changes to take full effect.

### About Docker Security and Installation Modes

After installing Docker using the official method above, you're running in **Standard Mode** - the Docker daemon runs with root privileges, and users in the `docker` group can access it.

**You may see this security warning during installation:**

> WARNING: Access to the remote API on a privileged Docker daemon is equivalent to root access on the host.

**What this means:** Anyone with Docker access (anyone in the `docker` group) effectively has root privileges, because they can mount the host filesystem, access the Docker socket, etc.

**Is this a problem for validator monitoring?**

For single-user validator setups, **Standard Mode is the recommended and appropriate choice** because:
- You're the only user on the machine
- You already have sudo access
- The dashboard requires specific Docker capabilities (socket access, filesystem mounts)
- Rootless mode can cause compatibility issues

**Want to learn more or need rootless Docker for security compliance?**

See the comprehensive guide: [FAQ: Docker Installation Modes](FAQ.md#what-docker-installation-mode-does-the-installer-use-can-i-use-rootless-mode)

This FAQ covers:
- Detailed comparison of Docker installation modes
- Why Standard Mode is recommended for validators
- Complete instructions for switching to rootless mode if required
- Dashboard access requirements and security best practices

---

## Common Issues and Fixes

### Issue 1: Old Package Conflicts

**Symptom:**
```
E: Package 'docker-ce' has no installation candidate
E: Conflicts with installed package 'docker.io'
```

**Solution:**
```bash
# Remove all old Docker packages
sudo apt-get remove docker docker-engine docker.io containerd runc

# Purge configuration files
sudo apt-get purge docker docker-engine docker.io containerd runc

# Remove leftover directories (optional - DESTROYS DATA)
# sudo rm -rf /var/lib/docker
# sudo rm -rf /var/lib/containerd

# Start fresh with Step 1 above
```

### Issue 2: Repository/Codename Mismatch

**Symptom:**
```
E: The repository 'https://download.docker.com/linux/ubuntu jammy Release' does not have a Release file.
```

**Solution:**
```bash
# Check your Ubuntu codename
lsb_release -cs
# Output: focal, jammy, etc.

# Edit Docker repo file
sudo nano /etc/apt/sources.list.d/docker.list

# Ensure it matches your codename (e.g., "focal" for 20.04, "jammy" for 22.04)
# Should look like:
# deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu focal stable

# Save and update
sudo apt-get update
```

### Issue 3: GPG Key Errors

**Symptom:**
```
GPG error: https://download.docker.com/linux/ubuntu focal Release: The following signatures couldn't be verified
```

**Solution:**
```bash
# Remove old key
sudo rm /etc/apt/keyrings/docker.asc

# Re-download Docker's GPG key
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc

# Verify key was downloaded
ls -l /etc/apt/keyrings/docker.asc

# Update package index
sudo apt-get update
```

### Issue 4: Docker Service Won't Start

**Symptom:**
```
Failed to start docker.service: Unit docker.service not found.
```

**Solution:**
```bash
# Check if Docker is installed
dpkg -l | grep docker-ce

# If not installed, reinstall
sudo apt-get install --reinstall docker-ce

# Start Docker service
sudo systemctl start docker

# Enable Docker to start on boot
sudo systemctl enable docker

# Check status
sudo systemctl status docker
```

### Issue 5: Firewall/iptables Conflicts

**Symptom:**
```
Error starting daemon: error initializing graphdriver: driver not supported
```

**Solution:**
```bash
# Switch iptables to legacy mode
sudo update-alternatives --set iptables /usr/sbin/iptables-legacy

# Switch ip6tables to legacy mode
sudo update-alternatives --set ip6tables /usr/sbin/ip6tables-legacy

# Restart Docker
sudo systemctl restart docker
```

### Issue 6: Permission Denied (Docker Socket)

**Symptom:**
```
Got permission denied while trying to connect to the Docker daemon socket
```

**Solution:**
```bash
# Check if docker group exists
getent group docker

# Add your user to docker group
sudo usermod -aG docker $USER

# Apply changes immediately
newgrp docker

# Or log out and back in

# Verify group membership
groups | grep docker
```

### Issue 7: Network/Proxy Issues

**Symptom:**
```
Could not connect to download.docker.com
```

**Solution:**
```bash
# Test connectivity
ping -c 3 download.docker.com

# If behind a proxy, configure apt:
sudo nano /etc/apt/apt.conf.d/proxy.conf

# Add:
# Acquire::http::Proxy "http://your-proxy:port";
# Acquire::https::Proxy "http://your-proxy:port";

# Retry installation
sudo apt-get update
```

### Issue 8: Kernel Module Issues (VMs/Cloud)

**Symptom:**
```
Error starting daemon: error initializing graphdriver: overlay not supported
```

**Solution:**
```bash
# Check kernel modules
lsmod | grep overlay

# Load overlay module
sudo modprobe overlay

# Load bridge netfilter module
sudo modprobe br_netfilter

# Make modules load on boot
cat <<EOF | sudo tee /etc/modules-load.d/docker.conf
overlay
br_netfilter
EOF

# Restart Docker
sudo systemctl restart docker
```

---

## Pre-Installation Conflict Check

Before installing Docker, run these checks:

```bash
#!/bin/bash
# Docker pre-installation check script

echo "=== Docker Pre-Installation Checks ==="
echo ""

# Check for conflicting packages
echo "Checking for conflicting packages..."
CONFLICTS=$(dpkg -l | grep -E "docker.io|podman-docker|docker-compose-v2" | awk '{print $2}')

if [ -n "$CONFLICTS" ]; then
    echo "WARNING: Found conflicting packages:"
    echo "$CONFLICTS"
    echo ""
    echo "Remove with:"
    echo "  sudo apt-get remove $CONFLICTS"
else
    echo "✓ No conflicting packages found"
fi

echo ""

# Check Ubuntu version
echo "Checking Ubuntu version..."
VERSION=$(lsb_release -rs)
VERSION_MAJOR="${VERSION%%.*}"

if [ "$VERSION_MAJOR" -ge 20 ]; then
    echo "✓ Ubuntu $VERSION is supported"
else
    echo "✗ Ubuntu $VERSION is NOT supported (requires 20.04+)"
fi

echo ""

# Check for existing Docker
echo "Checking for existing Docker installation..."
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    echo "✓ Docker found: $DOCKER_VERSION"
    echo "  (Will be upgraded if needed)"
else
    echo "✓ No Docker installation found (clean install)"
fi

echo ""
echo "=== Pre-Check Complete ==="
```

Save as `docker_precheck.sh`, make executable, and run:
```bash
chmod +x docker_precheck.sh
./docker_precheck.sh
```

---

## Post-Installation Verification

After installation, verify everything works:

```bash
# 1. Check Docker version
docker --version
# Expected: Docker version 20.10.x or later

# 2. Check Docker Compose version
docker compose version
# Expected: Docker Compose version v2.x.x

# 3. Check Docker service
sudo systemctl status docker
# Expected: active (running)

# 4. Run test container
docker run hello-world
# Expected: "Hello from Docker!" message

# 5. Check without sudo (if you added user to docker group)
docker ps
# Expected: No permission errors

# 6. Verify Docker info
docker info
# Expected: No errors, shows system info
```

---

## Troubleshooting Resources

If you encounter issues not covered here:

1. **Docker Documentation:** https://docs.docker.com/engine/install/ubuntu/
2. **Docker Forums:** https://forums.docker.com/
3. **Ubuntu Docker Guide:** https://ubuntu.com/server/docs/containers-docker
4. **XRPL Monitor FAQ:** [docs/FAQ.md](FAQ.md)

---

## Next Steps

Once Docker is installed and verified:

1. Return to XRPL Monitor installation: [README.md](../README.md#quick-start)
2. Run the installer: `sudo ./install.sh`
3. Docker Compose will be auto-installed if missing

---

## Notes for Validator Operators

- **Security:** Docker runs as root by default. Use user namespaces for additional security.
- **Updates:** Keep Docker updated: `sudo apt-get update && sudo apt-get upgrade docker-ce`
- **Monitoring:** Docker logs are in `/var/log/docker.log` (use `journalctl -u docker` on systemd)
- **Storage:** Docker stores data in `/var/lib/docker/` - ensure sufficient disk space

---

**Last Updated:** 2025-11-11
**Docker Version Tested:** 24.0+
**Ubuntu Versions Tested:** 20.04 LTS, 22.04 LTS, 24.04 LTS
