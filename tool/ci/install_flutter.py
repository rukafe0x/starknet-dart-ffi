"""Install the exact SDK archive into CI's temporary tools directory."""
import hashlib
import os
import platform
import subprocess
import sys
from pathlib import Path
from urllib.request import urlopen

ARCHIVES = {
    ("Linux", "x86_64"): ("linux/flutter_linux_3.50.2-stable.tar.xz", "7a625ddf6a3370342e36e9a8b81092150f02455457ba81a17286e1ad0fd71462"),
    ("Darwin", "arm64"): ("macos/flutter_macos_arm64_3.50.2-stable.zip", "b68ccf5b6632f71ab0c8c7071e9e5017880933a311c164a51c7d03719f7d9578"),
    ("Darwin", "x86_64"): ("macos/flutter_macos_3.50.2-stable.zip", "8f88d13c530affd56b358f0ca81468e44c58c9ce74bfc5c1e691766a994227cb"),
    ("Windows", "AMD64"): ("windows/flutter_windows_3.50.2-stable.zip", "66e36808bef44e7eea605e13cb18e809ff6529d4fbda8bb330a0a1e6603775e8"),
}
root = Path(os.environ["RUNNER_TEMP"]) / "starknet-tools"
root.mkdir(exist_ok=True)
name, expected = ARCHIVES[platform.system(), platform.machine()]
archive = root / Path(name).name
digest = hashlib.sha256()
with urlopen("https://storage.googleapis.com/flutter_infra_release/releases/stable/" + name) as response, archive.open("wb") as output:
    while chunk := response.read(1024 * 1024):
        digest.update(chunk)
        output.write(chunk)
if digest.hexdigest() != expected:
    sys.exit("Flutter archive digest mismatch")
if platform.system() == "Darwin":
    subprocess.run(["ditto", "-x", "-k", archive, root], check=True)
else:
    subprocess.run(["tar", "-xf", archive, "-C", root], check=True)
with open(os.environ["GITHUB_PATH"], "a", encoding="utf-8") as output:
    print(root / "flutter" / "bin", file=output)
with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as output:
    print(f"FLUTTER_ROOT={root / 'flutter'}", file=output)
