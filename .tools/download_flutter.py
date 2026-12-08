import os
import ssl
import sys
import time
import urllib.request

CA = r"C:\Users\Пользователь\AppData\Local\Programs\Python\Python311\Lib\site-packages\pip\_vendor\certifi\cacert.pem"
URL = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.50.2-stable.zip"
DEST = os.path.join(os.environ["TEMP"], "flutter_windows_3.50.2-stable.zip")

ctx = ssl.create_default_context(cafile=CA)
req = urllib.request.Request(URL, headers={"User-Agent": "dsh-setup/1.0"})

have = os.path.getsize(DEST) if os.path.exists(DEST) else 0
if have:
    req.add_header("Range", f"bytes={have}-")

t0 = time.time()
with urllib.request.urlopen(req, context=ctx, timeout=120) as r:
    total = int(r.headers.get("Content-Length", 0)) + have
    mode = "ab" if have and r.status == 206 else "wb"
    if mode == "wb":
        have = 0
    print(f"start: status={r.status} total={total/1e6:.0f}MB have={have/1e6:.0f}MB", flush=True)
    last = 0
    with open(DEST, mode) as f:
        while True:
            chunk = r.read(1 << 20)
            if not chunk:
                break
            f.write(chunk)
            have += len(chunk)
            if have - last > 100 * 1048576:
                last = have
                pct = 100.0 * have / total if total else 0
                print(f"  {have/1e6:7.0f}MB / {total/1e6:.0f}MB  {pct:5.1f}%  {have/1e6/(time.time()-t0):.1f} MB/s", flush=True)

print(f"DONE size={os.path.getsize(DEST)} elapsed={time.time()-t0:.0f}s", flush=True)
