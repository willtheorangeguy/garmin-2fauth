"""Build and test the Connect IQ preview with an installed official SDK."""
import argparse
import os
import re
from pathlib import Path
import shutil
import subprocess
import uuid
from urllib.parse import urlsplit
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[1]
TARGET = "fr170"


def sdk_path():
    configured = os.environ.get("CONNECTIQ_SDK")
    if configured:
        return Path(configured).expanduser().resolve()
    candidates = [
        Path(os.environ.get("APPDATA", "/nonexistent")) / "Garmin/ConnectIQ/current-sdk.cfg",
        Path.home() / "Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg",
        Path.home() / ".Garmin/ConnectIQ/current-sdk.cfg",
        Path.home() / ".config/Garmin/ConnectIQ/current-sdk.cfg",
    ]
    for config in candidates:
        if config.is_file():
            return Path(config.read_text(encoding="utf-8-sig").strip()).resolve()
    raise SystemExit("Install the official Garmin SDK and fr170 device profile, or set CONNECTIQ_SDK.")


def java_tool(sdk, name, *args, timeout=None, capture=False):
    command = ["java", "-cp", str(sdk / "bin/monkeybrains.jar"),
               "com.garmin.monkeybrains." + name, *map(str, args)]
    if capture:
        return subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE,
                              stderr=subprocess.STDOUT, text=True, timeout=timeout)
    return subprocess.run(command, cwd=ROOT, check=True, timeout=timeout)


def monkeydo(sdk, app, *, test=False):
    shell = sdk / "bin" / ("shell.exe" if os.name == "nt" else "shell")
    command = ["-s", shell, "-d", TARGET, "-f", app]
    if test:
        result = java_tool(sdk, "monkeydodeux.MonkeyDoDeux", *command,
                           "-t", timeout=120, capture=True)
        print(result.stdout, end="")
        # SDK 9.2 on Windows can return 1 even after reporting a successful suite.
        if not re.search(r"(?m)^PASSED \(passed=[1-9][0-9]*, failed=0, errors=0\)$", result.stdout):
            raise SystemExit("The simulator did not report a successful test run.")
    else:
        java_tool(sdk, "monkeydodeux.MonkeyDoDeux", *command)


def fixture_jungle(scenario, fixture_url):
    working = ROOT / ".local" / "fixture"
    resources = working / "resources"
    resources.mkdir(parents=True, exist_ok=True)
    namespace = uuid.UUID("9c714320-afd8-4996-b0ae-5de778ee767d")
    fixture_id = uuid.uuid5(namespace, scenario if fixture_url is None else fixture_url).hex
    manifest = (ROOT / "manifest.xml").read_text(encoding="utf-8")
    manifest = manifest.replace("656d81a845da4584b96f665316224ae8", fixture_id)
    (working / "manifest.xml").write_text(manifest, encoding="utf-8")
    base = fixture_url or "https://127.0.0.1:9443" + ("/" + scenario if scenario else "")
    properties = (
        "<properties>\n"
        '<property id="instanceName" type="string">Local fixture</property>\n'
        f'<property id="baseUrl" type="string">{escape(base)}</property>\n'
        '<property id="token" type="string">synthetic-fixture-only</property>\n'
        '<property id="lockSeconds" type="number">0</property>\n'
        "</properties>\n"
    )
    (resources / "fixture.xml").write_text(properties, encoding="utf-8")
    label = "2FAuth Relay Test" if fixture_url else "2FAuth Fixture"
    (resources / "fixture-name.xml").write_text(
        f'<strings><string id="AppName">{label}</string></strings>\n', encoding="utf-8"
    )
    jungle = working / "fixture.jungle"
    jungle.write_text(
        "project.manifest = manifest.xml\n"
        "base.sourcePath = ../../source\n"
        "base.resourcePath = ../../resources;resources\n",
        encoding="utf-8",
    )
    return jungle


def key_path(candidate):
    if candidate:
        key = Path(candidate).expanduser().resolve()
    elif os.environ.get("CONNECTIQ_KEY"):
        key = Path(os.environ["CONNECTIQ_KEY"]).expanduser().resolve()
    else:
        key = ROOT / ".local/developer-key.der"
    if not key.is_file():
        raise SystemExit("Set CONNECTIQ_KEY to an existing PKCS#8 DER developer key.")
    return key


def compile_app(sdk, key, action, scenario, fixture_url):
    output = ROOT / "build"
    output.mkdir(exist_ok=True)
    flags = []
    jungle = ROOT / "monkey.jungle"
    if action in ("fixture", "fixture-sideload"):
        jungle = fixture_jungle(scenario, fixture_url)
        output = output / "fixture"
        output.mkdir(exist_ok=True)
        app = output / ("TwoFAuthRelay.prg" if action == "fixture-sideload" else "TwoFAuthFixture.prg")
        flags.extend(["-d", TARGET])
    elif action == "package":
        app = output / "TwoFAuth-preview.iq"
        flags.extend(["-e", "-r"])
    else:
        app = output / ("TwoFAuth-tests.prg" if action == "test" else "TwoFAuth.prg")
        flags.extend(["-d", TARGET])
        if action == "test":
            flags.append("-t")
            jungle = ROOT / "tests.jungle"
        if action == "sideload":
            flags.append("-r")
    java_tool(sdk, "Monkeybrains", "-f", jungle, "-y", key, "-o", app, "-w", "-l", "0", *flags)
    if not app.is_file():
        raise SystemExit("The compiler did not produce the requested artifact.")
    print(f"{app.relative_to(ROOT)} ({app.stat().st_size:,} bytes)", flush=True)
    return app


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("doctor", "build", "sim", "sideload", "test", "package", "size",
                                           "fixture", "fixture-sideload", "simulator"))
    parser.add_argument("--key", help="Path to a PKCS#8 DER developer key")
    parser.add_argument("--scenario", default="", choices=("", "invalid", "revoked", "slow", "switch",
                        "disconnect", "rate", "error", "empty", "large", "malformed", "sensitive",
                        "expired", "zeros", "skew", "redirect"), help="Synthetic fixture scenario")
    parser.add_argument("--fixture-url", help="Trusted HTTPS origin of a synthetic phone-relay fixture")
    args = parser.parse_args()
    if args.action == "fixture-sideload":
        try:
            origin = urlsplit(args.fixture_url or "")
            if (origin.scheme != "https" or not origin.hostname or origin.username is not None
                    or origin.password is not None or origin.path not in ("", "/") or origin.query
                    or origin.fragment or not args.fixture_url.isascii() or origin.port == 0
                    or any(char.isspace() or char == "\\" for char in args.fixture_url)):
                raise ValueError()
        except ValueError:
            parser.error("fixture-sideload requires --fixture-url with a trusted HTTPS origin")
        args.fixture_url = args.fixture_url.rstrip("/")
    elif args.fixture_url:
        parser.error("--fixture-url is only available for fixture-sideload")
    if args.action == "size":
        for product in sorted((ROOT / "build").glob("*")):
            if product.suffix in {".iq", ".prg"}:
                print(f"{product.name}\t{product.stat().st_size:,} bytes")
        return
    sdk = sdk_path()
    if not (sdk / "bin/monkeybrains.jar").is_file() or not shutil.which("java"):
        raise SystemExit("The SDK compiler jar and a Java runtime are required.")
    if args.action == "doctor":
        print(sdk, flush=True)
        java_tool(sdk, "Monkeybrains", "-v")
        return
    if args.action == "simulator":
        launcher = sdk / "bin" / ("simulator.exe" if os.name == "nt" else "connectiq")
        subprocess.Popen([str(launcher)], cwd=launcher.parent)
        return
    app = compile_app(sdk, key_path(args.key), args.action, args.scenario, args.fixture_url)
    if args.action in ("sim", "test", "fixture"):
        monkeydo(sdk, app, test=args.action == "test")


if __name__ == "__main__":
    main()
