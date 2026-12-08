import json
import ssl
import urllib.request

try:
    import certifi
    CA = certifi.where()
except Exception:
    CA = None

if not CA:
    try:
        import pip._vendor.certifi as _c
        CA = _c.where()
    except Exception:
        CA = None

ctx = ssl.create_default_context(cafile=CA) if CA else ssl.create_default_context()

URL = "https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json"

with urllib.request.urlopen(URL, context=ctx, timeout=90) as resp:
    data = resp.read()

j = json.loads(data)
stable_branch = j["current_release"]["stable"]
release = next(r for r in j["releases"] if r["hash"] == stable_branch)

print("CA:", CA)
print("VERSION:", release["version"])
print("DART:", release.get("dart_sdk_version"))
print("DATE:", release.get("release_date"))
print("ARCHIVE:", release["archive"])
print("URL:", j["base_url"] + release["archive"])
print("SHA256:", release.get("sha256", "n/a"))
