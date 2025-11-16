#!/usr/bin/env python3
"""
CPU Monitor for rippled Process

Monitors CPU usage of rippled process using psutil.
Supports both Docker and native deployments.
"""

import logging
import subprocess
import psutil
from typing import Optional

logger = logging.getLogger(__name__)


class RippledCPUMonitor:
    """Monitor CPU usage of rippled process"""

    def __init__(self, docker_container: Optional[str] = None):
        """
        Initialize CPU monitor

        Args:
            docker_container: Docker container name if rippled runs in Docker
        """
        self.docker_container = docker_container
        self._rippled_pid: Optional[int] = None
        self._process: Optional[psutil.Process] = None
        self._last_cpu_percent: float = 0.0

        logger.info(f"CPU Monitor initialized (docker_container={docker_container or 'native'})")

    def _find_rippled_pid(self) -> Optional[int]:
        """
        Find rippled process PID

        Returns:
            PID of rippled process, or None if not found
        """
        try:
            if self.docker_container:
                # Docker: Get PID from container
                result = subprocess.run(
                    ['docker', 'inspect', '-f', '{{.State.Pid}}', self.docker_container],
                    capture_output=True,
                    text=True,
                    check=True,
                    timeout=5
                )
                pid = int(result.stdout.strip())

                if pid > 0:
                    logger.info(f"Found rippled PID: {pid} (Docker container: {self.docker_container})")
                    return pid
                else:
                    logger.warning(f"Docker container '{self.docker_container}' returned invalid PID: {pid}")
                    return None

            else:
                # Native: Try multiple methods to find rippled

                # Method 1: Try psutil first (works if collector is running natively)
                for proc in psutil.process_iter(['pid', 'name', 'cmdline']):
                    try:
                        # Match 'rippled' or '/usr/bin/rippled'
                        if 'rippled' in proc.info['name'].lower():
                            pid = proc.info['pid']
                            logger.info(f"Found rippled PID: {pid} (native process via psutil)")
                            return pid

                        # Match by cmdline
                        cmdline = proc.info.get('cmdline')
                        if cmdline and any('rippled' in arg for arg in cmdline):
                            pid = proc.info['pid']
                            logger.info(f"Found rippled PID: {pid} (native process via cmdline)")
                            return pid

                    except (psutil.NoSuchProcess, psutil.AccessDenied):
                        continue

                # Method 2: If collector runs in container, use pidof or pgrep via /proc
                # This works when /proc is mounted from host
                try:
                    result = subprocess.run(
                        ['pidof', 'rippled'],
                        capture_output=True,
                        text=True,
                        timeout=2
                    )
                    if result.returncode == 0:
                        pid = int(result.stdout.strip().split()[0])  # Get first PID if multiple
                        logger.info(f"Found rippled PID: {pid} (native process via pidof)")
                        return pid
                except (subprocess.TimeoutExpired, subprocess.CalledProcessError, ValueError):
                    pass

                # Method 3: Try pgrep as final fallback
                try:
                    result = subprocess.run(
                        ['pgrep', '-x', 'rippled'],
                        capture_output=True,
                        text=True,
                        timeout=2
                    )
                    if result.returncode == 0:
                        pid = int(result.stdout.strip().split('\n')[0])  # Get first PID
                        logger.info(f"Found rippled PID: {pid} (native process via pgrep)")
                        return pid
                except (subprocess.TimeoutExpired, subprocess.CalledProcessError, ValueError):
                    pass

                logger.warning("rippled process not found (native) - tried psutil, pidof, and pgrep")
                return None

        except subprocess.TimeoutExpired:
            logger.error(f"Timeout finding rippled PID (docker: {self.docker_container})")
            return None
        except subprocess.CalledProcessError as e:
            logger.error(f"Error finding rippled PID: {e}")
            return None
        except Exception as e:
            logger.error(f"Unexpected error finding rippled PID: {e}", exc_info=True)
            return None

    def get_cpu_percent(self) -> Optional[float]:
        """
        Get current CPU usage percentage

        Returns:
            CPU usage percentage (0-100+), or None if unavailable
        """
        try:
            # Use docker stats for Docker containers (more accurate than psutil for containers)
            if self.docker_container:
                return self._get_cpu_docker()

            # Use psutil for native deployments
            return self._get_cpu_psutil()

        except Exception as e:
            logger.error(f"Error getting CPU usage: {e}", exc_info=True)
            return None

    def _get_cpu_docker(self) -> Optional[float]:
        """
        Get CPU usage via docker stats (for Docker deployments)

        Returns:
            CPU usage percentage, or None if unavailable
        """
        try:
            result = subprocess.run(
                ['docker', 'stats', self.docker_container, '--no-stream', '--format', '{{.CPUPerc}}'],
                capture_output=True,
                text=True,
                check=True,
                timeout=5
            )

            # Output is like "30.57%" - strip % and convert to float
            cpu_str = result.stdout.strip().rstrip('%')
            cpu_percent = float(cpu_str)

            self._last_cpu_percent = cpu_percent
            return cpu_percent

        except subprocess.TimeoutExpired:
            logger.error(f"Timeout getting CPU for container: {self.docker_container}")
            return None
        except subprocess.CalledProcessError as e:
            logger.error(f"Error getting CPU for container: {e}")
            return None
        except (ValueError, IndexError) as e:
            logger.error(f"Error parsing docker stats output: {e}")
            return None

    def _get_cpu_psutil(self) -> Optional[float]:
        """
        Get CPU usage via psutil (for native deployments)

        Returns:
            CPU usage percentage, or None if unavailable
        """
        try:
            # Find PID if not cached
            if self._rippled_pid is None:
                self._rippled_pid = self._find_rippled_pid()

                if self._rippled_pid is None:
                    return None

                # Create Process object
                self._process = psutil.Process(self._rippled_pid)

            # Verify process still exists
            if not self._process.is_running():
                logger.warning(f"rippled process (PID {self._rippled_pid}) is no longer running")
                self._rippled_pid = None
                self._process = None
                return None

            # Get CPU percent (non-blocking, uses cached value)
            # First call returns 0.0, subsequent calls return accurate value
            cpu_percent = self._process.cpu_percent(interval=None)

            # Store for next iteration
            self._last_cpu_percent = cpu_percent

            return cpu_percent

        except psutil.NoSuchProcess:
            logger.warning(f"rippled process (PID {self._rippled_pid}) no longer exists")
            self._rippled_pid = None
            self._process = None
            return None

        except psutil.AccessDenied:
            logger.error(f"Access denied reading CPU for PID {self._rippled_pid}")
            return None

    def __repr__(self) -> str:
        return (
            f"RippledCPUMonitor(pid={self._rippled_pid}, "
            f"cpu={self._last_cpu_percent:.1f}%)"
        )
