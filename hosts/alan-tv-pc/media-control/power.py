"""Observe and control the Pulse-Eight adapter and Kodi application."""

import os
import re
import subprocess
import time
from threading import Lock


class MediaError(RuntimeError):
    pass


def run(command, timeout, input_text=None):
    try:
        return subprocess.run(
            command, input=input_text, capture_output=True, text=True, timeout=timeout
        )
    except (OSError, subprocess.TimeoutExpired) as error:
        raise MediaError(f"{os.path.basename(command[0])} did not complete") from error


def wait_for(check, timeout, message):
    deadline = time.monotonic() + timeout
    while time.monotonic() < deadline:
        try:
            if result := check():
                return result
        except MediaError:
            # The TV and Kodi can briefly stop responding during startup.
            pass
        time.sleep(0.5)
    raise MediaError(message)


class Television:
    def __init__(self, cec_client, adapter):
        self.command = [cec_client, adapter, "-s", "-d", "1"]
        self.lock = Lock()

    def cec(self, command):
        result = run(self.command, 6, f"{command}\n")
        if result.returncode:
            raise MediaError("The Pulse-Eight CEC adapter did not respond")
        return result.stdout

    def read(self):
        match = re.search(r"power status: (on|standby)\s*$", self.cec("pow 0"), re.MULTILINE)
        if not match:
            raise MediaError("TV power state is unavailable")
        return match[1] == "on"

    def status(self):
        with self.lock:
            return self.read()

    def set(self, on):
        with self.lock:
            try:
                if self.read() == on:
                    return
            except MediaError:
                # Discrete CEC commands are safe to send when state is unknown.
                pass
            self.cec("on 0" if on else "standby 0")
            wait_for(lambda: self.read() == on, 20, "TV did not confirm the requested power state")


class KodiPower:
    def __init__(self, pgrep, systemctl, rpc):
        self.status_command = [pgrep, "-u", str(os.getuid()), "-x", "kodi.bin"]
        self.systemctl = [systemctl, "--user"]
        self.rpc = rpc
        self.lock = Lock()

    def status(self):
        result = run(self.status_command, 2)
        if result.returncode in (0, 1):
            return result.returncode == 0
        raise MediaError("Could not check whether Kodi is running")

    def set(self, on):
        with self.lock:
            if on and not self.status():
                result = run(self.systemctl + ["start", "tv-kodi.service"], 5)
                if result.returncode:
                    raise MediaError("Could not launch Kodi in the Sway session")
            elif not on and self.status():
                # Quit through Kodi so it can save playback and library state.
                try:
                    self.rpc("Application.Quit")
                except MediaError:
                    # Kodi may close its socket before returning the reply.
                    pass
            # Quitting takes over 10 seconds while the Jellyfin add-on stops, and
            # over 30 when Kodi is asked to quit while it is still starting.
            wait_for(lambda: self.status() == on, 45, "Kodi did not reach the requested power state")
