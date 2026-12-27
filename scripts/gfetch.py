#!/usr/bin/env python3

import argparse
import ast
import json
import re
import subprocess
from pathlib import Path


def command_output(*args):
    try:
        return subprocess.run(
            args,
            check=True,
            capture_output=True,
            text=True,
        ).stdout.strip()
    except (FileNotFoundError, subprocess.CalledProcessError):
        return ""


def shell_version():
    output = command_output("gnome-shell", "--version")
    if output:
        match = re.search(r"(\d+(?:\.\d+)*)", output)
        if match:
            return match.group(1)
    return "Unknown"


def interface_setting(key):
    output = command_output("gsettings", "get", "org.gnome.desktop.interface", key)
    if not output:
        return "Unknown"
    try:
        value = str(ast.literal_eval(output))
    except (SyntaxError, ValueError):
        value = output
    if key == "font-name":
        value = re.sub(r"\s+\d+(?:\.\d+)?$", "", value)
    return value


def live_extensions():
    try:
        result = subprocess.run(
            [
                "gdbus",
                "call",
                "--session",
                "--dest",
                "org.gnome.Shell",
                "--object-path",
                "/org/gnome/Shell",
                "--method",
                "org.gnome.Shell.Extensions.ListExtensions",
            ],
            check=True,
            capture_output=True,
            text=True,
        )
    except FileNotFoundError:
        return None, "gdbus not found"
    except subprocess.CalledProcessError:
        return None, "requires an active GNOME session to list loaded extensions"

    output = result.stdout.strip()
    if not output:
        return None, "requires an active GNOME session to list loaded extensions"

    extensions = {}
    parts = re.split(r",\s*'([A-Za-z0-9@._-]+)'\s*:\s*\{", output)
    for index in range(1, len(parts), 2):
        uuid = parts[index]
        block = parts[index + 1].split("}, '", 1)[0]

        name_match = re.search(r"'name': <'((?:[^'\\]|\\.)*)'", block)
        url_match = re.search(r"'url': <'((?:[^'\\]|\\.)*)'", block)
        enabled_match = re.search(r"'enabled': <(true|false)", block)
        state_match = re.search(r"'state': <([0-9.]+)", block)

        name = name_match.group(1) if name_match else uuid
        url = url_match.group(1) if url_match else ""
        enabled = enabled_match.group(1) == "true" if enabled_match else False
        state = float(state_match.group(1)) if state_match else 0

        extensions[uuid] = {
            "name": name,
            "url": url,
            "enabled": enabled,
            "state": state,
        }
    return extensions, None


def configured_extension_uuids():
    output = command_output(
        "gsettings",
        "get",
        "org.gnome.shell",
        "enabled-extensions",
    )
    try:
        value = json.loads(output.replace("'", '"'))
        return set(value) if isinstance(value, list) else set()
    except json.JSONDecodeError:
        return set()


def installed_extension_metadata():
    extensions = {}
    for base in (
        Path.home() / ".local/share/gnome-shell/extensions",
        Path("/usr/share/gnome-shell/extensions"),
    ):
        if not base.is_dir():
            continue
        for directory in base.iterdir():
            metadata_path = directory / "metadata.json"
            if not directory.is_dir() or not metadata_path.is_file():
                continue
            try:
                metadata = json.loads(metadata_path.read_text())
            except (json.JSONDecodeError, OSError):
                continue
            name = metadata.get("name") or directory.name
            extensions[directory.name] = {
                "name": name,
                "url": metadata.get("url", ""),
                "enabled": False,
                "state": 0,
            }
    return extensions


live, live_error = live_extensions()
if live is None:
    live = {}
installed = installed_extension_metadata()
configured = configured_extension_uuids()

loaded = sorted(
    (
        details
        for details in live.values()
        if details["enabled"] and details["state"] == 1
    ),
    key=lambda details: details["name"].casefold(),
)

unloaded_uuids = set(installed)
unloaded_uuids.update(uuid for uuid, details in live.items() if not details["enabled"])

unloaded = []
for uuid in unloaded_uuids:
    if uuid in configured:
        continue
    details = live.get(uuid) or installed.get(uuid)
    if details:
        unloaded.append(details)
unloaded.sort(key=lambda details: details["name"].casefold())

parser = argparse.ArgumentParser(description="Display GNOME system and extension info.")
parser.add_argument("-md", action="store_true", help="Format output as Markdown")
args = parser.parse_args()
md = args.md

def format_field(label, value):
    if md:
        return f"- **{label}:** {value}"
    return f"{label}: {value}"


print(format_field("Shell", f"GNOME {shell_version()}"))
print(format_field("Cursor theme", interface_setting("cursor-theme")))
print(format_field("Icon theme", interface_setting("icon-theme")))
print(format_field("System font", interface_setting("font-name")))
print()
print(f"**Extensions ({len(loaded)}):**" if md else f"Extensions ({len(loaded)}):")
if live_error:
    print(f"- Unknown ({live_error})")
elif loaded:
    for index, details in enumerate(loaded, start=1):
        if md and details["url"]:
            print(f"{index}. [{details['name']}]({details['url']})")
        else:
            link = f" ({details['url']})" if details["url"] else ""
            print(f"{index}. {details['name']}{link}")
else:
    print("- None")

if unloaded:
    print()
    print(
        "Installed but not enabled: "
        + ", ".join(details["name"] for details in unloaded)
        + "."
    )
