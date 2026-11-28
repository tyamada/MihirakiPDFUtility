#!/usr/bin/env python3
"""Regenerate summaries and combined listings from the checked-in iOS metadata."""

from pathlib import Path
import sys

BASE_DIR = Path(__file__).resolve().parents[1]
FIELDS = {
    "name": "【アプリ名 / App Name】 (Max 30)",
    "subtitle": "【サブタイトル / Subtitle】 (Max 30)",
    "keywords": "【キーワード / Keywords】 (Max 100)",
    "promotional_text": "【プロモーションテキスト / Promotional Text】 (Max 170)",
    "release_notes": "【新機能 / What's New】 (Max 4000)",
    "description": "【詳細説明 / Description】 (Max 4000)",
    "support_url": "【サポートURL】",
    "privacy_url": "【プライバシーポリシーURL】",
    "marketing_url": "【マーケティングURL】",
}


def read_metadata(directory):
    locales = sorted(path for path in (directory / "metadata").iterdir() if path.is_dir())
    if not locales:
        raise ValueError(f"No metadata locales in {directory}")
    return {
        locale.name: {
            field: (locale / f"{field}.txt").read_text(encoding="utf-8").strip()
            for field in FIELDS
        }
        for locale in locales
    }


def validate_app_store_metadata(metadata):
    character_limits = {
        "name": 30,
        "subtitle": 30,
        "promotional_text": 170,
        "description": 4000,
        "release_notes": 4000,
    }
    errors = []
    for locale, fields in metadata.items():
        for field, limit in character_limits.items():
            length = len(fields[field])
            if length > limit:
                errors.append(f"[{locale}] {field}: {length} characters (maximum {limit})")
        keyword_bytes = len(fields["keywords"].encode("utf-8"))
        if keyword_bytes > 100:
            errors.append(f"[{locale}] keywords: {keyword_bytes} UTF-8 bytes (maximum 100)")
    if errors:
        raise ValueError("\n".join(errors))


def write_summary(directory, metadata, purpose):
    lines = [
        "# App Store Connect Metadata Summary",
        "",
        purpose,
        "",
        f"Counts below are based on the current localized files in `{directory.name}/metadata/`.",
        "",
        "## Locale Coverage & Lengths",
        "",
        "| Locale | App Name (≤30 chars) | Subtitle (≤30 chars) | Keywords (≤100 UTF-8 bytes) | Description (≤4000 chars) |",
        "| :--- | :--- | :--- | :--- | :--- |",
    ]
    for locale, fields in metadata.items():
        name = fields["name"]
        subtitle = fields["subtitle"]
        keyword_bytes = len(fields["keywords"].encode("utf-8"))
        lines.append(
            f"| `{locale}` | {name} ({len(name)}) | {subtitle} ({len(subtitle)}) "
            f"| {keyword_bytes} bytes | {len(fields['description'])} chars |"
        )

    lines.extend(["", "## Directory Structure", "", "```", "metadata/"])
    for locale in metadata:
        lines.append(f"  {locale}/")
        lines.extend(f"    {field}.txt" for field in FIELDS)
    lines.append("```")
    (directory / "METADATA_SUMMARY.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def write_combined_listings(directory, metadata):
    for locale, fields in metadata.items():
        sections = [
            f"{heading}\n{fields[field]}"
            for field, heading in FIELDS.items()
        ]
        # Keep the existing combined file format, including the adjacent URL fields.
        text = "\n\n".join(sections[:6] + ["\n".join(sections[6:])])
        (directory / f"metadata_{locale}.txt").write_text(text + "\n", encoding="utf-8")


def main():
    app_store_dir = BASE_DIR / "AppStoreConnect"
    listing_dir = BASE_DIR / "store_listing"
    try:
        app_store = read_metadata(app_store_dir)
        listing = read_metadata(listing_dir)
        validate_app_store_metadata(app_store)
        write_summary(
            app_store_dir, app_store,
            "**提出用 / Submission source** — Use `AppStoreConnect/metadata/` for App Store Connect submissions.",
        )
        write_summary(
            listing_dir, listing,
            "**履歴用 / Historical reference** — Use `AppStoreConnect/metadata/` for App Store Connect submissions.",
        )
        write_combined_listings(listing_dir, listing)
    except (OSError, ValueError) as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1
    print(f"Generated summaries for {len(app_store)} App Store and {len(listing)} listing locales.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
