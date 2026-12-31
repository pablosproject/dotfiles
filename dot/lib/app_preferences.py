"""Export and import the app preferences selected in apps/.

Usage: app_preferences.py export|import APPS_DIR DRY_RUN(0|1) VAULT [APP]

A snapshot is also the selection: export updates only the fields it already has,
so commands, hosts, and paths left out of it never reach the repository. Import
merges those fields and keeps every other local preference. To follow a new
field, add it to the snapshot by hand.
"""
import copy
import datetime
import json
import os
import plistlib
import subprocess
import sys

HOME = os.path.expanduser("~")
LIBRARY = os.path.join(HOME, "Library")
# Dictionaries followed as a whole: their keys are the user's own entries.
WHOLE = {"GlobalKeyMap", "Custom Color Presets", "PointerActions"}


class Skip(Exception):
    """This app cannot be handled now; the others can."""


class Domain:
    """A plist snapshot of a macOS preferences domain."""

    whole = False
    label = ""
    # atomic: copy each value as a unit, so that an empty shortcut stays disabled.

    def __init__(self, snapshot, domain, atomic=False):
        self.snapshot, self.domain, self.atomic = snapshot, domain, atomic

    def read_snapshot(self):
        with open(self.snapshot, "rb") as handle:
            return plistlib.load(handle)

    def write_snapshot(self, data):
        replace(self.snapshot, plistlib.dumps(data, sort_keys=False))

    def read_live(self):
        result = subprocess.run(["defaults", "export", self.domain, "-"], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        return plistlib.loads(result.stdout) if result.returncode == 0 and result.stdout.strip() else {}

    def write_live(self, data, before):
        changed = {key: value for key, value in data.items() if key not in before or before[key] != value}
        result = subprocess.run(["defaults", "import", self.domain, "-"], input=plistlib.dumps(changed))
        if result.returncode:
            raise Skip("defaults import non riuscito")

    def backup(self, folder, data):
        replace(os.path.join(folder, self.domain + ".plist"), plistlib.dumps(data))


class Json:
    """A JSON snapshot of a settings file."""

    atomic = False

    def __init__(self, snapshot, path, whole=False, create=False, label=""):
        self.label = label
        self.snapshot, self.path, self.whole, self.create = snapshot, path, whole, create

    def read_snapshot(self):
        return read_json(self.snapshot)

    def write_snapshot(self, data):
        replace(self.snapshot, dump_json(data))

    def read_live(self):
        if os.path.exists(self.path):
            return read_json(self.path)
        if self.create:
            return None
        raise Skip("impostazioni non trovate: aprire l'app una volta e chiuderla")

    def write_live(self, data, before):
        replace(os.path.realpath(self.path), dump_json(data))

    def backup(self, folder, data):
        if data is not None:
            replace(os.path.join(folder, os.path.basename(self.path)), dump_json(data))


def read_json(path):
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def dump_json(data):
    return (json.dumps(data, indent=2, ensure_ascii=False) + "\n").encode("utf-8")


def replace(path, content):
    mode = os.stat(path).st_mode & 0o777 if os.path.exists(path) else 0o600
    temporary = path + ".dot-tmp"
    with open(temporary, "wb") as handle:
        handle.write(content)
    os.chmod(temporary, mode)
    os.replace(temporary, path)


def by_guid(items):
    """iTerm2 profiles by Guid, or None for any other list."""
    if isinstance(items, list) and items and all(isinstance(i, dict) and "Guid" in i for i in items):
        return {item["Guid"]: item for item in items}
    return None


def select(snapshot, live, whole=False):
    """The live values of the fields the snapshot has."""
    if whole:
        return live
    if isinstance(snapshot, dict) and isinstance(live, dict):
        return {k: select(v, live[k], k in WHOLE) if k in live else v for k, v in snapshot.items()}
    profiles = by_guid(live)
    if by_guid(snapshot) and profiles:
        return [select(item, profiles.get(item["Guid"], item)) for item in snapshot]
    return live


def merge(live, snapshot):
    """Live preferences with the snapshot's fields on top."""
    if isinstance(live, dict) and isinstance(snapshot, dict):
        return {**live, **{k: merge(live.get(k), v) for k, v in snapshot.items()}}
    wanted = by_guid(snapshot)
    if wanted and by_guid(live):
        merged = [merge(item, wanted.pop(item["Guid"], {})) for item in live]
        return merged + list(wanted.values())
    return copy.deepcopy(snapshot)


def changes(old, new, path=""):
    if isinstance(old, dict) and isinstance(new, dict):
        for key in {**old, **new}:
            yield from changes(old.get(key), new.get(key), "%s/%s" % (path, key) if path else str(key))
    elif by_guid(old) and by_guid(new):
        yield from changes(by_guid(old), by_guid(new), path)
    elif old != new:
        yield "%s: %s -> %s" % (path, show(old), show(new))


def show(value):
    if value is None:
        return "(assente)"
    if isinstance(value, (dict, list, bytes)):
        return "(%d elementi)" % len(value) if not isinstance(value, bytes) else "(dati)"
    text = str(value)
    return text if len(text) <= 50 else text[:47] + "..."


def report(name, lines):
    print("%s: %d modifiche" % (name, len(lines)))
    for line in lines[:15]:
        print("  " + line)
    if len(lines) > 15:
        print("  ... e altre %d" % (len(lines) - 15))


def apps(folder, vault):
    """name -> (application, process, sources)"""

    def at(name):
        return os.path.join(folder, name)

    support = os.path.join(LIBRARY, "Application Support")
    docker = os.path.join(LIBRARY, "Group Containers", "group.com.docker", "settings-store.json")
    settings = os.path.join(vault, ".obsidian") if vault else ""
    obsidian = [
        Json(at("obsidian/%s.json" % name), os.path.join(settings, name + ".json"), whole, True, name)
        for name, whole in (
            ("app", False),
            ("appearance", False),
            ("hotkeys", True),
            ("core-plugins", True),
            ("community-plugins", True),
        )
    ]
    return {
        "amethyst": ("Amethyst", "Amethyst", [Domain(at("amethyst.plist"), "com.amethyst.Amethyst")]),
        "rectangle": (
            "Rectangle",
            "Rectangle",
            [Domain(at("rectangle.plist"), "com.knollsoft.Rectangle", atomic=True)],
        ),
        "iterm2": ("iTerm", "iTerm2", [Domain(at("iterm2.plist"), "com.googlecode.iterm2")]),
        "docker-desktop": ("Docker", "com.docker.backend", [Json(at("docker-desktop.json"), docker)]),
        "bazecor": ("Bazecor", "Bazecor", [Json(at("bazecor.json"), os.path.join(support, "Bazecor", "config.json"))]),
        "obsidian": ("Obsidian", "Obsidian", obsidian),
    }


def check(name, application, vault):
    folders = os.environ.get("DOT_APPLICATIONS") or "/Applications:" + os.path.join(HOME, "Applications")
    if not any(os.path.isdir(os.path.join(f, application + ".app")) for f in folders.split(":")):
        raise Skip("app non installata")
    if name == "obsidian":
        if not vault:
            raise Skip("indicare il vault con --vault CARTELLA")
        if not os.path.isdir(os.path.join(vault, ".obsidian")):
            raise Skip("nessuna cartella .obsidian in %s: aprire prima il vault" % vault)


def running(process):
    return subprocess.run(["pgrep", "-x", process], stdout=subprocess.DEVNULL).returncode == 0


def export(name, sources, dry):
    pending = []
    for source in sources:
        old, live = source.read_snapshot(), source.read_live()
        if live:
            new = {k: live.get(k, v) for k, v in old.items()} if source.atomic else select(old, live, source.whole)
            pending += [(source, new, line) for line in changes(old, new, source.label)]
    if not pending:
        print("%s: già aggiornato" % name)
        return
    report(name, [line for _, _, line in pending])
    if not dry:
        for source, new in {id(s): (s, n) for s, n, _ in pending}.values():
            source.write_snapshot(new)


def plan(name, process, sources):
    """[(source, before, after)] for the files import would change."""
    planned, lines = [], []
    for source in sources:
        before = source.read_live()
        wanted = source.read_snapshot()
        if before is None:
            after = wanted
        else:
            after = {**before, **wanted} if source.atomic else merge(before, wanted)
        if source.whole and isinstance(after, list):
            after = (before or []) + [item for item in after if item not in (before or [])]
        found = list(changes(before, after, source.label))
        if found:
            planned.append((source, before, after))
            lines += found
    if not planned:
        print("%s: già allineato" % name)
        return []
    report(name, lines)
    if running(process):
        raise Skip("app aperta: chiuderla e ripetere, altrimenti annullerebbe le modifiche")
    return planned


def main():
    action, folder, dry, vault = sys.argv[1], sys.argv[2], sys.argv[3] == "1", sys.argv[4]
    known = apps(folder, os.path.abspath(os.path.expanduser(vault)) if vault else "")
    wanted = sys.argv[5:] or list(known)
    if wanted[0] not in known:
        sys.exit("Errore: app sconosciuta: %s (disponibili: %s)" % (wanted[0], ", ".join(known)))

    planned, skipped = {}, False
    for name in wanted:
        application, process, sources = known[name]
        try:
            check(name, application, vault)
            if action == "export":
                export(name, sources, dry)
            else:
                try:
                    planned[name] = plan(name, process, sources)
                except Skip as reason:
                    if not dry:
                        raise
                    print("%s: %s" % (name, reason))
        except (Skip, OSError, ValueError) as reason:
            print("%s: saltato, %s" % (name, reason))
            skipped = True
    failed = skipped and len(sys.argv) > 5

    planned = {name: items for name, items in planned.items() if items}
    if dry:
        print("Dry-run: nessuna scrittura.")
    elif action == "export":
        print("Controllare prima del commit: git diff -- apps")
    elif planned:
        try:
            answer = input("Applicare le modifiche a %s? [s/N] " % ", ".join(planned))
        except EOFError:
            answer = ""
        if answer.strip().lower() not in ("s", "si", "sì"):
            sys.exit("Preferenze delle app non applicate.")
        stamp = datetime.datetime.now().strftime("apps-%Y%m%d-%H%M%S-%f")
        backup = os.path.join(HOME, ".local", "state", "dotfiles", "backups", stamp)
        for name, items in planned.items():
            os.makedirs(os.path.join(backup, name), mode=0o700)
            try:
                for source, before, _ in items:
                    source.backup(os.path.join(backup, name), before)
                for source, before, after in items:
                    source.write_live(after, before or {})
                print("%s: applicato" % name)
            except (Skip, OSError) as reason:
                print("%s: non riuscito, %s" % (name, reason))
                failed = True
        print("Backup delle preferenze precedenti: " + backup)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
