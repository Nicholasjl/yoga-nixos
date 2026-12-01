from contextlib import ExitStack, closing
from pathlib import Path
from selectors import DefaultSelector, EVENT_READ
from fcntl import ioctl
import subprocess
import sys
from time import monotonic

from evdev import InputDevice, ecodes


def find_switch(stack, name):
    for node in Path("/sys/class/input").glob("event*/device/name"):
        if node.read_text().strip() == name:
            return stack.enter_context(closing(InputDevice(
                "/dev/input/" + node.parents[1].name
            )))
    raise RuntimeError(f"Input switch not found: {name}")


def switch_is_on(device, code):
    state = bytearray(8)
    ioctl(device.fd, 0x8008451B, state, True)  # EVIOCGSW
    return bool(state[code // 8] & (1 << (code % 8)))


def main(systemctl, busctl):
    with ExitStack() as stack:
        lid = find_switch(stack, "Lid Switch")
        tablet = find_switch(stack, "Lenovo Yoga Tablet Mode Control switch")
        selector = stack.enter_context(DefaultSelector())
        selector.register(lid, EVENT_READ, ecodes.SW_LID)
        selector.register(tablet, EVENT_READ, ecodes.SW_TABLET_MODE)
        deadline = None

        while True:
            timeout = None if deadline is None else max(0, deadline - monotonic())
            for key, _ in selector.select(timeout):
                for event in key.fileobj.read():
                    if event.type == ecodes.EV_SYN and event.code == ecodes.SYN_DROPPED:
                        raise RuntimeError("Missed input events, reopening switches")
                    if event.type != ecodes.EV_SW or event.code != key.data:
                        continue
                    if key.fileobj is tablet:
                        if event.value:
                            deadline = None
                    else:
                        closed = event.value and not switch_is_on(tablet, ecodes.SW_TABLET_MODE)
                        deadline = monotonic() + 1.0 if closed else None

            if deadline is None or monotonic() < deadline:
                continue
            deadline = None
            if not switch_is_on(lid, ecodes.SW_LID) or switch_is_on(tablet, ecodes.SW_TABLET_MODE):
                continue
            docked = subprocess.check_output([
                busctl, "get-property", "org.freedesktop.login1",
                "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "Docked",
            ], text=True).strip()
            if docked == "b false":
                print("Lid closed for one second in laptop mode, requesting suspend", flush=True)
                subprocess.run([systemctl, "suspend"], check=False)


if __name__ == "__main__":
    main(*sys.argv[1:])
