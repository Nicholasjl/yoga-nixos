import json
import statistics
import time
from collections import deque
from pathlib import Path

BAT = Path("/sys/class/power_supply/BAT1")
RAPL = Path("/sys/class/powercap/intel-rapl:0")
OUT = Path("/run/yoga-power/status.json")


def number(path):
    try:
        return int(path.read_text())
    except (OSError, ValueError):
        return None


def previous_rates():
    design = number(BAT / "energy_full_design")
    if design is None:
        return []
    model = (BAT / "model_name").read_text().strip()
    history = Path("/var/lib/upower") / f"history-rate-{model}-{design // 1000000}.dat"
    try:
        rows = history.read_text().splitlines()
    except OSError:
        return []
    rates = []
    for line in rows:
        parts = line.split()
        if len(parts) == 3 and parts[2] == "discharging":
            try:
                age = time.time() - float(parts[0])
                rate = float(parts[1])
            except ValueError:
                continue
            if 0 <= age < 7 * 86400 and rate > 0:
                rates.append(rate)
    return rates[-30:]


def runtime_label(energy, watts):
    if energy is None or not watts:
        return "续航待估"
    minutes = round(60 * energy / 1000000 / watts)
    hours, minutes = divmod(minutes, 60)
    return f"{hours}时{minutes:02d}分" if hours else f"{minutes}分"


def main():
    recent = deque(previous_rates(), maxlen=30)
    current = deque(maxlen=30)
    previous = None
    while True:
        now = time.monotonic()
        counter = number(RAPL / "energy_uj")
        cpu = None
        if counter is not None and previous is not None:
            before, start = previous
            difference = counter - before
            if difference < 0:
                difference += number(RAPL / "max_energy_range_uj") or 0
            if difference >= 0:
                cpu = difference / ((now - start) * 1000000)
        previous = (counter, now) if counter is not None else None
        status = (BAT / "status").read_text().strip()
        energy = number(BAT / "energy_now")
        rate = (number(BAT / "power_now") or 0) / 1000000
        if status == "Discharging":
            if rate > 0:
                current.append(rate)
                recent.append(rate)
            watts = f"{rate:.1f} W" if rate > 0 else "功耗待测"
            eta = runtime_label(energy, statistics.mean(current) if current else None)
            detail = "电池放电功耗；续航按最近放电均值估算"
            prefix = "约 "
        else:
            current.clear()
            watts = f"CPU {cpu:.1f} W" if cpu is not None else "外接电源"
            eta = runtime_label(energy, statistics.median(recent) if recent else None)
            detail = "插电时显示 CPU 封装功耗；拔电续航按近期电池放电记录估算"
            prefix = "拔电约 "
        text = f"{watts}  ·  {prefix if eta != '续航待估' else ''}{eta}"
        temp = OUT.with_suffix(".tmp")
        temp.write_text(json.dumps({"text": text, "tooltip": detail}, ensure_ascii=False))
        temp.replace(OUT)
        time.sleep(4)


if __name__ == "__main__":
    main()
