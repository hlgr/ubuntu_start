from pathlib import Path
import os
import subprocess
from gi.repository import Gio

UBUNTU = "ubuntu-appindicators@ubuntu.com"
UPSTREAM = "appindicatorsupport@rgcjonas.gmail.com"


def is_thinkpad():
    for field in ("product_family", "product_version", "product_name"):
        path = Path("/sys/class/dmi/id") / field
        if path.is_file() and "thinkpad" in path.read_text().lower():
            return True
    return False


def chatgpt_launcher():
    files = subprocess.check_output(["dpkg-query", "-L", "chatgpt"], text=True)
    launchers = [Path(line) for line in files.splitlines()
                 if line.startswith("/usr/share/applications/") and line.endswith(".desktop")]
    visible = {app.get_id() for app in Gio.AppInfo.get_all() if app.should_show()}
    for path in sorted(launchers, key=lambda path: path.name.lower() != "chatgpt.desktop"):
        desktop_id = path.relative_to("/usr/share/applications").as_posix().replace("/", "-")
        if desktop_id in visible:
            return desktop_id
    raise SystemExit("Kein sichtbarer ChatGPT-Starter im installierten DEB gefunden.")


def favorites(thinkpad, chatgpt):
    return ["firefox.desktop", "eu.betterbird.Betterbird.desktop" if thinkpad else "steam.desktop",
            "org.gnome.Nautilus.desktop", "org.gnome.Ptyxis.desktop", "com.rtosta.zapzap.desktop",
            "ch.threema.threema-desktop.desktop" if thinkpad else "org.equicord.equibop.desktop",
            chatgpt]


def set_default_terminal():
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    config.mkdir(parents=True, exist_ok=True)
    preferred = "org.gnome.Ptyxis.desktop:new-window"
    for name in ("ubuntu-xdg-terminals.list", "gnome-xdg-terminals.list", "xdg-terminals.list"):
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
    # Eine bereits aktivierte Upstream-Installation weiterverwenden.
    roots = [Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share"),
             Path("/usr/local/share"), Path("/usr/share")]
    upstream_present = any((base / "gnome-shell/extensions" / UPSTREAM / "metadata.json").is_file()
                           for base in roots)
    use_upstream = upstream_present and UPSTREAM in enabled and UPSTREAM not in disabled
    active, other = (UPSTREAM, UBUNTU) if use_upstream else (UBUNTU, UPSTREAM)
    apps = favorites(is_thinkpad(), chatgpt_launcher())
    new_enabled = [item for item in enabled if item != other]
    if active not in new_enabled:
        new_enabled.append(active)
    new_disabled = [item for item in disabled if item != active]
    if (use_upstream or upstream_present) and other not in new_disabled:
        new_disabled.append(other)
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
