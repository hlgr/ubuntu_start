import json
import sys
import tempfile
from pathlib import Path

directory = Path(sys.argv[1])
directory.mkdir(parents=True, exist_ok=True)
config = directory / "org.jdownloader.settings.GraphicalUserInterfaceSettings.json"
settings = json.loads(config.read_text()) if config.exists() else {}
ads = (
    "bannerenabled", "specialdealsenabled", "specialdealoboomdialogvisibleonstartup",
    "premiumalertetacolumnenabled", "premiumalertspeedcolumnenabled", "premiumalerttaskcolumnenabled",
)
if any(settings.get(key) is not False for key in ads):
    settings.update(dict.fromkeys(ads, False))
    with tempfile.NamedTemporaryFile(mode="w", dir=directory, delete=False) as tmp:
        json.dump(settings, tmp, ensure_ascii=False, indent=2)
        tmp.write("\n")
    Path(tmp.name).replace(config)
