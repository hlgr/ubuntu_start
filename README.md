**[CachyOS und Arch Linux mit GNOME](cachyos/README.md)** · Die drei Arch-Skripte liegen im Ordner `cachyos`. Die folgende Anleitung gilt für Ubuntu.

# Ubuntu 26.04 LTS · Legion, XMG, ThinkPad X1 Carbon, X1 Yoga und T1g Gen 9

Das gemeinsame Setup v6 übernimmt die Pakete aus Legion v3 und X1 v9 für Ubuntu Desktop auf amd64.

## Start

Repository mit `git clone https://github.com/hlgr/ubuntu_start.git` klonen. Im Projektordner das Setup als angemeldeter GNOME-Benutzer starten.

```bash
bash ubuntu_start.sh
```

Von einem anderen Arbeitsverzeichnis aus funktioniert auch `bash /pfad/zum/Projektordner/ubuntu_start.sh`. Der Ordner `intern` gehört neben das Skript.

## Auswahl

Beim Start fragt das Setup nach Betterbird (Flathub) und Threema Desktop Beta (offizielle Flatpak-Referenz). Auf Lenovo-Geräten mit erkanntem T99W696 (PCI 17cb:0308) kommt die Frage nach dem FCC/SAR-Unlock hinzu. Mit **j** installieren, mit **Enter** überspringen. Überspringen behält bereits installierte Apps und einen vorhandenen Unlock. Die Auswahl lässt sich beim nächsten Start ergänzen.

Beim T1g Gen 9 werden RTX 5070 Laptop GPU und Snapdragon X61 unabhängig voneinander geprüft. Ubuntu wählt den empfohlenen NVIDIA-Treiber für die sichtbare GPU. Bei abweichender Modemkennung zeigt die Hardware-Diagnose im Wartungsmenü Qualcomm-PCI-Geräte einschließlich Subsystemkennung.

Der Lenovo-Installer v4.0.0 enthält auch Lenovos Suspend-Fix. Bei bereits funktionierendem Mobilfunk kann der Schritt übersprungen werden. Nach einer Erstinstallation des Unlocks neu starten. WWAN-Diagnose, Modemaktivierung und Hersteller-Uninstaller sind im Wartungsmenü verfügbar.

## Fester Desktop

Stock-GNOME mit Adwaita und Cantarell, die Super-Pfeil-Tastenkürzel, das schwarze Ptyxis-Standardprofil mit weißer Schrift in Monospace 11 sowie klassisches Touchpad-Scrollen sind feste Bestandteile. Jeder normale Durchlauf setzt die acht vorgesehenen Tastenkürzel einzeln. Eigene Multimedia-Belegungen und weitere Tastenkürzel bleiben erhalten. Es entstehen keine neuen Shortcut-Sicherungen. Für die GNOME-Sitzung nach dem Abmelden über das Zahnrad **GNOME** wählen.

Spotify wird auf allen Geräten installiert. Abgeschlossene X1- und Legion-Einrichtungen erhalten die Ergänzungen. Bei einer frischen Installation werden die Paketquellen vor einem gemeinsamen APT-Update und der Pakettransaktion vorbereitet. Zusätzliche Treiber- und Herstellerinstallationen sowie fehlende Basiswerkzeuge können weitere Aufrufe oder Eingaben erfordern.

Ptyxis ist das Standardterminal für den angemeldeten Benutzer in Ubuntu und Stock-GNOME. Ein Terminalaufruf über xdg-terminal-exec öffnet ein neues Ptyxis-Fenster.

## GNOME-Favoriten und Statussymbole

Das Setup setzt die Favoriten beim Aufruf für den angemeldeten Benutzer. Die ThinkPad-Erkennung nutzt die Modellangaben der Firmware und funktioniert auch ohne WWAN.

| Platz | ThinkPads (Carbon, Yoga und T1g) | Gaming-Notebooks (Legion und XMG) |
|---|---|---|
| 1 | Firefox | Firefox |
| 2 | Betterbird | Steam |
| 3 | Dateien | Dateien |
| 4 | Ptyxis | Ptyxis |
| 5 | ZapZap | ZapZap |
| 6 | Threema Beta | Equibop |
| 7 | ChatGPT | ChatGPT |

Betterbird und Threema bleiben optional. GNOME zeigt die zugehörigen Favoriten an, sobald die Apps installiert sind. Fehlt eine App, rücken die sichtbaren Symbole zusammen.

AppIndicator wird über das Ubuntu-Paket `gnome-shell-ubuntu-extensions` installiert und auch in der GNOME-Sitzung aktiviert. Eine bereits aktivierte Upstream-Kopie wird weiterverwendet. Falls die Shell neu installierte Erweiterungen erst beim Sitzungsstart einliest, einmal ab- und wieder anmelden.

## Grafik und Spiele

Ubuntu aktualisiert Kernel und Pakete. Das Setup aktiviert die Ubuntu-Paketkomponenten einschließlich Restricted, lässt ubuntu-drivers den empfohlenen Desktop-Treiber für die erkannte NVIDIA-GPU installieren und ergänzt die passenden 32-Bit-Grafikbibliotheken für Steam. Der Grafikmodus im UEFI bleibt dir überlassen. Falls die RTX bei der Einrichtung unsichtbar ist, einen Modus mit aktiver NVIDIA-GPU wählen.

Am X1 Carbon lässt sich unter **Einstellungen → Bildschirme** die Bildwiederholrate auf 120 Hz stellen. Die NVIDIA-Schritte gelten für Geräte mit sichtbarer NVIDIA-GPU.

Nach dem Neustart in **Einstellungen → Bildschirme** am Legion **2560 × 1600 und 240 Hz** wählen. Am XMG die native Auflösung und gewünschte Bildwiederholrate des eingebauten Panels wählen. Falls Ubuntu bei der Treiberinstallation ein MOK-Passwort anfordert, beim nächsten Start im blauen Menü **Enroll MOK** wählen und die Registrierung mit diesem Passwort abschließen.

Im Wartungsmenü **Hardware-Diagnose** aufrufen. Bei **nvidia-smi** sollte die jeweilige RTX Laptop GPU mit Treiberversion erscheinen. Im Hybridmodus darf der erste OpenGL-Test Intel (Legion) oder AMD (XMG) anzeigen. Der zweite fordert gezielt NVIDIA an und sollte die RTX nennen. **vulkaninfo** listet die verfügbaren Vulkan-Geräte. Falls ein bestimmtes Steam-Spiel auf der integrierten GPU startet, unter **Eigenschaften → Allgemein → Startoptionen** für dieses Spiel eintragen:

```text
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only %command%
```

Das Setup installiert aus den Ubuntu-Paketquellen auch `mesa-vulkan-drivers` für die integrierte GPU und `mangohud` für das Leistungs-Overlay. Zum Anzeigen von FPS und Frametimes in den Steam-Startoptionen des Spiels `mangohud %command%` eintragen. Bei Verwendung der NVIDIA-Startoptionen oben `%command%` durch `mangohud %command%` ersetzen.

## Programme und Wartung

Das ArtCraft-Repository liefert den Launcher und die sechs Apps PhotoCraft, LightCraft, PDFCraft, WordCraft, DeckCraft und GridCraft. Das Setup prüft den Fingerabdruck des Signaturschlüssels. Updates kommen über die normale APT-Aktualisierung.

Aus dem X1-Setup v8 übernommen sind Firefox mit deutschem Sprachpaket aus dem Mozilla-Repository, ChatGPT als DEB, Steam als Valve-DEB, Nextcloud mit Nautilus-Integration, GNOME Tweaks und Terminal, FFmpeg und Multimedia-Codecs. ZapZap, Equibop, Bambu Studio und VLC kommen systemweit von Flathub und NordVPN mit GUI vom Hersteller. GNOME Software bevorzugt DEB, dann Flatpak, dann Snap.

Das Wartungsmenü mit Updates, Firmwareprüfung, Standby-Test, Diagnose und Rückbau von Desktop-Einstellungen öffnest du im Projektordner mit folgendem Befehl.

```bash
bash ubuntu_start.sh --menue
```

Firmwareupdates separat am Netzteil bestätigen. Vor dem Entfernen des Firefox-Snaps das Profil im neuen Firefox prüfen und bei Bedarf migrieren. Vorhandene Shortcut-Sicherungen früherer Versionen lassen sich über das Wartungsmenü wiederherstellen.
