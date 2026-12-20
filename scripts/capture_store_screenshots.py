#!/usr/bin/env python3
"""Automated 3-device App Store screenshot capture for Mihiraki: PDF Utility.

Supports:
  - iphone : Dynamic Island iPhone (1206x2622)
  - duo    : iPhone Duo unfolded display (--display=1, 1398x2034)
  - ipad   : iPad 13-inch (2064x2752)

Requires Debug build (uses #if DEBUG launch arguments in ContentView.swift).
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import time

BUNDLE_ID = "com.tyamada.MihirakiPDFUtility"
PROJECT_NAME = "MihirakiPDFUtility.xcodeproj"
SCHEME_NAME = "MihirakiPDFUtility"

DEVICE_SPECS = {
    "iphone": {
        "name_prefixes": ("iPhone 18 Pro", "iPhone 17 Pro"),
        "exclude_substrings": ("Max",),
        "display_arg": None,
        "expected_size": (1206, 2622),
        "default_edit_mode": "auto",
    },
    "duo": {
        "name_prefixes": ("iPhone Duo",),
        "exclude_substrings": (),
        "display_arg": "1",
        "expected_size": (1398, 2034),
        "default_edit_mode": "thumbnails",
    },
    "ipad": {
        "name_prefixes": ("iPad Pro 13-inch", "iPad Air 13-inch"),
        "exclude_substrings": (),
        "display_arg": None,
        "expected_size": (2064, 2752),
        "default_edit_mode": "thumbnails",
    },
}

LOCALE_MAP = {
    "en": "en_US",
    "en-US": "en_US",
    "ja": "ja_JP",
    "ko": "ko_KR",
    "zh-Hans": "zh_Hans_CN",
    "zh-Hant": "zh_Hant_TW",
    "de": "de_DE",
    "de-DE": "de_DE",
    "fr": "fr_FR",
    "fr-FR": "fr_FR",
    "it": "it_IT",
    "es": "es_ES",
    "es-ES": "es_ES",
    "es-MX": "es_MX",
    "pt": "pt_BR",
    "pt-BR": "pt_BR",
    "th": "th_TH",
    "vi": "vi_VN",
    "id": "id_ID",
    "nb": "nb_NO",
    "hi": "hi_IN",
    "ms": "ms_MY",
    "nl": "nl_NL",
    "nl-NL": "nl_NL",
    "sv": "sv_SE",
    "da": "da_DK",
    "fi": "fi_FI",
    "pl": "pl_PL",
    "cs": "cs_CZ",
    "el": "el_GR",
    "ar": "ar_SA",
    "ar-SA": "ar_SA",
    "tr": "tr_TR",
    "ro": "ro_RO",
    "hu": "hu_HU",
    "uk": "uk_UA",
    "he": "he_IL",
    "sk": "sk_SK",
    "hr": "hr_HR",
    "ca": "ca_ES",
    "fil": "fil_PH",
    "ne": "ne_NP",
}


def parse_ios_runtime_version(runtime: str) -> tuple[int, ...] | None:
    prefix = "com.apple.CoreSimulator.SimRuntime.iOS-"
    if not runtime.startswith(prefix):
        return None
    parts: list[int] = []
    for token in runtime[len(prefix):].split("-"):
        if token.isdigit():
            parts.append(int(token))
        else:
            break
    return tuple(parts) if len(parts) >= 2 else None


def select_simulator_for_class(devices: dict, device_class: str) -> tuple[str, str, tuple[int, ...]]:
    """Select the newest available iOS simulator matching device_class.

    Returns (udid, device_name, ios_version_tuple).
    """
    if device_class not in DEVICE_SPECS:
        raise ValueError(f"Unsupported device class: {device_class}")
    spec = DEVICE_SPECS[device_class]
    candidates: list[tuple[tuple[int, ...], int, str, str]] = []

    for runtime, entries in devices.items():
        version = parse_ios_runtime_version(runtime)
        if version is None:
            continue
        for device in entries:
            if not device.get("isAvailable"):
                continue
            name = device.get("name", "")
            if any(ex in name for ex in spec["exclude_substrings"]):
                continue
            for priority, prefix in enumerate(spec["name_prefixes"]):
                if name == prefix or name.startswith(prefix + " ("):
                    # Higher version wins, then earlier prefix priority
                    candidates.append((version, -priority, name, device["udid"]))
                    break

    if not candidates:
        raise RuntimeError(
            f"No available simulator found for device class '{device_class}' "
            f"(prefixes: {spec['name_prefixes']})"
        )
    best = max(candidates)
    return best[3], best[2], best[0]


def read_png_dimensions(path: Path) -> tuple[int, int]:
    """Read (width, height) from a PNG header without third-party dependencies."""
    header = path.read_bytes()[:24]
    if len(header) < 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        raise ValueError(f"Not a valid PNG file: {path}")
    return struct.unpack(">II", header[16:24])


def apple_language_for(code: str) -> str:
    if code == "no":
        return "nb"
    if code == "nl-NL":
        return "nl"
    if code == "ar-SA":
        return "ar"
    return code


def apple_locale_for(code: str) -> str:
    normalized = apple_language_for(code)
    return LOCALE_MAP.get(normalized, normalized.replace("-", "_"))


def build_launch_arguments(
    lang: str,
    pdf_path_in_container: str | None,
    view_mode: str,
    rtl: bool,
) -> list[str]:
    apple_lang = apple_language_for(lang)
    args = [
        "-AppleLanguages",
        f"({apple_lang})",
        "-AppleLocale",
        apple_locale_for(lang),
        "-screenshotViewMode",
        view_mode,
        "-screenshotRTL",
        "true" if rtl else "false",
        "-screenshotSuppressBadgeToast",
    ]
    if pdf_path_in_container:
        args.extend(["-screenshotPDF", pdf_path_in_container])
    return args


def list_available_devices() -> dict:
    raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "--json"])
    return json.loads(raw)["devices"]


def build_debug_app(repo_root: Path, derived_data: Path) -> Path:
    cmd = [
        "xcodebuild",
        "-project",
        str(repo_root / PROJECT_NAME),
        "-scheme",
        SCHEME_NAME,
        "-configuration",
        "Debug",
        "-destination",
        "generic/platform=iOS Simulator",
        "-derivedDataPath",
        str(derived_data),
        "CODE_SIGNING_ALLOWED=NO",
        "build",
    ]
    subprocess.run(cmd, check=True)
    app_path = derived_data / "Build" / "Products" / "Debug-iphonesimulator" / "MihirakiPDFUtility.app"
    if not app_path.is_dir():
        raise RuntimeError(f"Built .app not found at {app_path}")
    return app_path


def run_simctl(args: list[str], check: bool = True) -> subprocess.CompletedProcess:
    return subprocess.run(["xcrun", "simctl", *args], check=check, capture_output=True, text=True)


def boot_and_prepare_simulator(udid: str, app_path: Path, pdf_source: Path | None) -> str | None:
    run_simctl(["boot", udid], check=False)
    run_simctl(["bootstatus", udid, "-b"])
    run_simctl(
        [
            "status_bar",
            udid,
            "override",
            "--time",
            "9:41",
            "--batteryState",
            "charged",
            "--batteryLevel",
            "100",
            "--wifiBars",
            "3",
            "--cellularMode",
            "active",
            "--cellularBars",
            "4",
        ],
        check=False,
    )
    run_simctl(["install", udid, str(app_path)])
    if pdf_source is None:
        return None
    container = run_simctl(["get_app_container", udid, BUNDLE_ID, "data"]).stdout.strip()
    docs_dir = Path(container) / "Documents"
    docs_dir.mkdir(parents=True, exist_ok=True)
    dest = docs_dir / pdf_source.name
    shutil.copy2(pdf_source, dest)
    return str(dest)


def capture_shot(
    udid: str,
    device_class: str,
    lang: str,
    shot: str,
    pdf_in_container: str | None,
    rtl: bool,
    wait_seconds: float,
    output_path: Path,
) -> tuple[int, int]:
    spec = DEVICE_SPECS[device_class]
    view_mode = "spread" if shot == "spread" else spec["default_edit_mode"]
    launch_args = build_launch_arguments(lang, pdf_in_container, view_mode, rtl)

    run_simctl(["terminate", udid, BUNDLE_ID], check=False)
    run_simctl(["launch", udid, BUNDLE_ID, *launch_args])
    time.sleep(wait_seconds)

    output_path.parent.mkdir(parents=True, exist_ok=True)
    cmd = ["io", udid, "screenshot"]
    if spec["display_arg"] is not None:
        cmd.append(f"--display={spec['display_arg']}")
    cmd.append(str(output_path))
    run_simctl(cmd)

    dims = read_png_dimensions(output_path)
    expected = spec["expected_size"]
    if dims != expected and dims != (expected[1], expected[0]):
        print(
            f"[WARN] {output_path.name}: got {dims[0]}x{dims[1]}, expected {expected[0]}x{expected[1]}",
            file=sys.stderr,
        )
    return dims


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--devices",
        default="iphone,duo,ipad",
        help="Comma-separated device classes from: iphone, duo, ipad",
    )
    parser.add_argument(
        "--languages",
        default="en,ja",
        help="Comma-separated language codes (e.g. nb,hi,ms)",
    )
    parser.add_argument(
        "--shots",
        default="edit,spread",
        help="Comma-separated shots from: edit, spread",
    )
    parser.add_argument("--pdf", type=Path, default=None, help="Path to sample PDF to open automatically")
    parser.add_argument("--rtl", action="store_true", default=True, help="Open sample PDF in RTL mode (default: true)")
    parser.add_argument("--ltr", action="store_true", help="Open sample PDF in LTR mode")
    parser.add_argument("--wait-seconds", type=float, default=6.0, help="Seconds to wait after launch before capture")
    parser.add_argument("--app-path", type=Path, default=None, help="Prebuilt Debug MihirakiPDFUtility.app path")
    parser.add_argument(
        "--derived-data",
        type=Path,
        default=Path("/tmp/MihirakiPDFUtilityScreenshotBuild"),
        help="DerivedData directory for xcodebuild",
    )
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=Path("/tmp/MihirakiPDFUtilityScreenshots"),
        help="Directory to write captured PNGs",
    )
    parser.add_argument("--list-simulators", action="store_true", help="Print selected simulators and exit")
    parser.add_argument("--dry-run", action="store_true", help="Print capture plan without booting simulators")
    parser.add_argument("--shutdown-after", action="store_true", help="Shut down each simulator after capture")
    args = parser.parse_args(argv)

    repo_root = Path(__file__).resolve().parents[1]
    device_classes = [d.strip() for d in args.devices.split(",") if d.strip()]
    languages = [l.strip() for l in args.languages.split(",") if l.strip()]
    shots = [s.strip() for s in args.shots.split(",") if s.strip()]
    rtl = not args.ltr

    devices = list_available_devices()
    selected = {dc: select_simulator_for_class(devices, dc) for dc in device_classes}

    if args.list_simulators or args.dry_run:
        summary = {
            "simulators": {
                dc: {"udid": info[0], "name": info[1], "ios": ".".join(map(str, info[2]))}
                for dc, info in selected.items()
            },
            "languages": languages,
            "shots": shots,
            "rtl": rtl,
            "output_dir": str(args.output_dir),
        }
        print(json.dumps(summary, ensure_ascii=False, indent=2))
        return 0

    if args.pdf is not None and not args.pdf.is_file():
        raise SystemExit(f"PDF file not found: {args.pdf}")

    app_path = args.app_path if args.app_path is not None else build_debug_app(repo_root, args.derived_data)

    results = []
    for dc in device_classes:
        udid, name, ver = selected[dc]
        print(f"==> [{dc}] Booting {name} (iOS {'.'.join(map(str, ver))}, {udid})")
        pdf_in_container = boot_and_prepare_simulator(udid, app_path, args.pdf)
        try:
            for lang in languages:
                for shot in shots:
                    out = args.output_dir / dc / f"{dc}-{lang}-{shot}.png"
                    dims = capture_shot(udid, dc, lang, shot, pdf_in_container, rtl, args.wait_seconds, out)
                    print(f"    Captured {out} ({dims[0]}x{dims[1]})")
                    results.append({"device": dc, "lang": lang, "shot": shot, "path": str(out), "size": list(dims)})
        finally:
            run_simctl(["terminate", udid, BUNDLE_ID], check=False)
            run_simctl(["status_bar", udid, "clear"], check=False)
            if args.shutdown_after:
                run_simctl(["shutdown", udid], check=False)

    print(json.dumps({"captured": len(results), "files": results}, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
