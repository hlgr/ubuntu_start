from pathlib import Path
import os
import subprocess
from gi.repository import Gio


UPSTREAM = "appindicatorsupport@rgcjonas.gmail.com"


def is_thinkpad():
    for field in ("product_family", "product_version", "product_name"):
        path = Path("/sys/class/dmi/id") / field
        if path.is_file() and "thinkpad" in path.read_text().lower():
            return True
    return False


def chatgpt_launcher():
    result = subprocess.run(["pacman", "-Qlq", "chatgpt-bin"], text=True, capture_output=True)
    ids = [Path(p).name for p in result.stdout.splitlines()
           if p.startswith("/usr/share/applications/") and p.endswith(".desktop")]
    return next((name for name in ids if "chatgpt" in name.lower()), next(iter(ids), "chatgpt.desktop"))


def favorites(thinkpad, chatgpt):
    return ["firefox.desktop", "eu.betterbird.Betterbird.desktop" if thinkpad else "steam.desktop",
            "org.gnome.Nautilus.desktop", "org.gnome.Ptyxis.desktop", "com.rtosta.zapzap.desktop",
            "ch.threema.threema-desktop.desktop" if thinkpad else "org.equicord.equibop.desktop",
            chatgpt]


def set_default_terminal():
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    config.mkdir(parents=True, exist_ok=True)
    preferred = "org.gnome.Ptyxis.desktop:new-window"
    for name in ("gnome-xdg-terminals.list", "xdg-terminals.list"):
        path = config / name
        old = path.read_text() if path.exists() else ""
        lines = [line for line in old.splitlines() if line.strip() != preferred]
        updated = "\n".join([preferred, *lines]) + "\n"
        if updated != old:
            path.write_text(updated)


def configure():
    shell = Gio.Settings.new("org.gnome.shell")
    enabled = shell.get_strv("enabled-extensions")
    disabled = shell.get_strv("disabled-extensions")
    apps = favorites(is_thinkpad(), chatgpt_launcher())
    new_enabled = list(dict.fromkeys([*enabled, UPSTREAM]))
    new_disabled = [item for item in disabled if item != UPSTREAM]
    shell.delay()
    if not all((shell.set_strv("favorite-apps", apps),
                shell.set_strv("enabled-extensions", new_enabled),
                shell.set_strv("disabled-extensions", new_disabled),
                shell.set_boolean("disable-user-extensions", False))):
        shell.revert()
        raise SystemExit("Die GNOME-Einstellungen sind für diesen Benutzer gesperrt.")
    set_default_terminal()
    shell.apply()
    Gio.Settings.sync()
    print("Favoriten gesetzt und AppIndicator aktiviert. Bei Bedarf einmal ab- und anmelden.")


if __name__ == "__main__":
    configure()
