from contextlib import closing
import fcntl
import os
from pathlib import Path
import subprocess

from evdev import InputDevice, ecodes


def set_tablet_mode(enabled):
    mode = Path(os.environ["XDG_RUNTIME_DIR"]) / "yoga-dock-mode"
    temp = mode.with_suffix(".tmp")
    temp.write_text("tablet" if enabled else "pc")
    temp.replace(mode)
    subprocess.run(
        ["systemctl", "--user", "start" if enabled else "stop", "yoga-rotation.service"],
        check=True,
    )
    if not enabled:
        subprocess.run(["niri", "msg", "output", "eDP-1", "transform", "normal"], check=True)


switch_name = "Lenovo Yoga Tablet Mode Control switch"
device = next(
    node.parents[1].name for node in Path("/sys/class/input").glob("event*/device/name")
    if node.read_text().strip() == switch_name
)
with closing(InputDevice("/dev/input/" + device)) as switch:
    # Read EVIOCGSW so a login or service restart while folded also enables rotation.
    state = bytearray(8)
    fcntl.ioctl(switch.fd, 0x8008451B, state, True)
    set_tablet_mode(bool(state[0] & (1 << ecodes.SW_TABLET_MODE)))
    for event in switch.read_loop():
        if event.type == ecodes.EV_SW and event.code == ecodes.SW_TABLET_MODE:
            set_tablet_mode(bool(event.value))
