#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
install -Dm644 Legion-Mono.palette "${XDG_DATA_HOME:-$HOME/.local/share}/org.gnome.Ptyxis/palettes/Legion-Mono.palette"
/usr/bin/python3 - <<'PY'
from gi.repository import Gio
import uuid

app = Gio.Settings.new("org.gnome.Ptyxis")
profiles = app.get_strv("profile-uuids")
profile_id = app.get_string("default-profile-uuid") or next(iter(profiles), uuid.uuid4().hex)
if profile_id not in profiles:
    assert app.set_strv("profile-uuids", [*profiles, profile_id])
assert app.set_string("default-profile-uuid", profile_id)
profile = Gio.Settings.new_with_path("org.gnome.Ptyxis.Profile", f"/org/gnome/Ptyxis/Profiles/{profile_id}/")
assert profile.set_string("palette", "Legion-Mono")
assert profile.set_double("opacity", 1.0)
assert app.set_boolean("use-system-font", False)
assert app.set_string("font-name", "Monospace 11")
touchpad = Gio.Settings.new("org.gnome.desktop.peripherals.touchpad")
assert touchpad.set_boolean("natural-scroll", False)
Gio.Settings.sync()
PY
