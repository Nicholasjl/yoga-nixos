import json
import os
import subprocess
import tempfile
from datetime import datetime, timedelta, timezone
from pathlib import Path

home = Path.home() / ".codex"
subprocess.run(
    ["/run/current-system/sw/bin/codex", "-c",
     'chatgpt_base_url="https://chatgpt.com/backend-api/"', "debug", "models"],
    check=True, stdout=subprocess.DEVNULL, timeout=90,
)
cache = json.loads((home / "models_cache.json").read_bytes())
fetched = datetime.fromisoformat(cache["fetched_at"].replace("Z", "+00:00"))
age = datetime.now(timezone.utc) - fetched
if not timedelta(minutes=-1) <= age <= timedelta(minutes=10):
    raise RuntimeError("Codex did not refresh its account model cache")
models = cache["models"]
if not models or not all(m.get("slug") for m in models):
    raise ValueError("Invalid Codex model catalog")

target = home / "model-catalogs" / "openai.json"
target.parent.mkdir(parents=True, exist_ok=True)
payload = json.dumps({"models": models}, ensure_ascii=False).encode()
if not target.exists() or target.read_bytes() != payload:
    with tempfile.NamedTemporaryFile(dir=target.parent, delete=False) as tmp:
        try:
            tmp.write(payload)
            tmp.flush()
            os.fsync(tmp.fileno())
            tmp.close()
            os.replace(tmp.name, target)
        finally:
            Path(tmp.name).unlink(missing_ok=True)
print(f"OpenAI catalog verified: {len(models)} models, fetched {fetched.isoformat()}")
