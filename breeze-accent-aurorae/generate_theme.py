#!/usr/bin/env python3
"""Generate the BreezeAccent Aurorae theme using the current KDE accent color."""

import argparse
import configparser
import os
import shutil
import subprocess
import time
from pathlib import Path

MANAGED_THEMES: dict[str, dict[str, object]] = {
    "BreezeAccent": {
        "color_scheme": "BreezeBlack",
        "default_active_bg": (0, 0, 0),
        "default_inactive_bg": (0, 0, 0),
        "default_active_fg": (252, 252, 252),
        "default_inactive_fg": (161, 169, 177),
    },
    "BreezeAnthraciteAccent": {
        "color_scheme": "BreezeAnthracite",
        "default_active_bg": (39, 44, 49),
        "default_inactive_bg": (32, 36, 40),
        "default_active_fg": (252, 252, 252),
        "default_inactive_fg": (161, 169, 177),
    },
}


def parse_rgb(val: str, default: tuple[int, int, int]) -> tuple[int, int, int]:
    try:
        parts = [int(x.strip()) for x in val.split(",")[:3]]
        if len(parts) == 3 and all(0 <= c <= 255 for c in parts):
            return (parts[0], parts[1], parts[2])
    except Exception:
        pass
    return default


def to_hex(rgb: tuple[int, int, int]) -> str:
    return f"#{rgb[0]:02x}{rgb[1]:02x}{rgb[2]:02x}"


def adjust(rgb: tuple[int, int, int], factor: float) -> tuple[int, int, int]:
    if factor >= 1.0:
        # Blend toward white
        t = min(1.0, factor - 1.0)
        return tuple(min(255, int(c + (255 - c) * t)) for c in rgb)  # type: ignore[return-value]
    return tuple(max(0, int(c * factor)) for c in rgb)  # type: ignore[return-value]


def contrast_fg(rgb: tuple[int, int, int]) -> str:
    lum = (0.299 * rgb[0] + 0.587 * rgb[1] + 0.114 * rgb[2]) / 255.0
    return "#000000" if lum > 0.45 else "#ffffff"


def _read_wm_colors(
    kdeglobals_cfg: configparser.ConfigParser,
    theme_name: str | None,
) -> tuple[tuple[int, int, int], tuple[int, int, int], tuple[int, int, int], tuple[int, int, int]]:
    spec = MANAGED_THEMES.get(theme_name or "")
    if spec is not None:
        scheme_name = str(spec["color_scheme"])
        scheme_cfg = configparser.ConfigParser(interpolation=None, strict=False)
        for base in (
            Path.home() / ".local" / "share" / "color-schemes",
            Path("/usr/share/color-schemes"),
        ):
            candidate = base / f"{scheme_name}.colors"
            if candidate.exists():
                scheme_cfg.read(candidate, encoding="utf-8")
                break
        def_abg = spec["default_active_bg"]
        def_ibg = spec["default_inactive_bg"]
        def_afg = spec["default_active_fg"]
        def_ifg = spec["default_inactive_fg"]
        return (
            parse_rgb(scheme_cfg.get("WM", "activeBackground", fallback=""), def_abg),  # type: ignore[arg-type]
            parse_rgb(scheme_cfg.get("WM", "inactiveBackground", fallback=""), def_ibg),  # type: ignore[arg-type]
            parse_rgb(scheme_cfg.get("WM", "activeForeground", fallback=""), def_afg),  # type: ignore[arg-type]
            parse_rgb(scheme_cfg.get("WM", "inactiveForeground", fallback=""), def_ifg),  # type: ignore[arg-type]
        )

    return (
        parse_rgb(kdeglobals_cfg.get("WM", "activeBackground", fallback="0,0,0"), (0, 0, 0)),
        parse_rgb(kdeglobals_cfg.get("WM", "inactiveBackground", fallback="0,0,0"), (0, 0, 0)),
        parse_rgb(kdeglobals_cfg.get("WM", "activeForeground", fallback="252,252,252"), (252, 252, 252)),
        parse_rgb(kdeglobals_cfg.get("WM", "inactiveForeground", fallback="136,136,136"), (136, 136, 136)),
    )


def read_kde_colors(theme_name: str | None = None) -> dict[str, str]:
    cfg = configparser.ConfigParser(interpolation=None, strict=False)
    kdeglobals = Path.home() / ".config" / "kdeglobals"
    if kdeglobals.exists():
        cfg.read(kdeglobals, encoding="utf-8")

    accent_str = (
        cfg.get("General", "AccentColor", fallback="").strip()
        or cfg.get("Colors:Selection", "DecorationFocus", fallback="").strip()
        or cfg.get("Colors:Button", "DecorationFocus", fallback="").strip()
        or cfg.get("General", "LastUsedCustomAccentColor", fallback="").strip()
        or "61,212,37"
    )
    accent = parse_rgb(accent_str, (61, 212, 37))

    active_bg, inactive_bg, active_fg, inactive_fg = _read_wm_colors(cfg, theme_name)

    return {
        "accent": to_hex(accent),
        "accent_hover": to_hex(adjust(accent, 1.22)),
        "accent_pressed": to_hex(adjust(accent, 0.78)),
        "accent_fg": contrast_fg(accent),
        "active_bg": to_hex(active_bg),
        "inactive_bg": to_hex(inactive_bg),
        "active_fg_rgb": ",".join(map(str, active_fg)),
        "inactive_fg_rgb": ",".join(map(str, inactive_fg)),
        "inactive_border": "#333333",
        "inactive_btn_bg": "#3a3a3a",
        "inactive_btn_fg": "#b8b8b8",
    }


def make_decoration_svg(c: dict[str, str]) -> str:
    # 9-slice layout with 6px rounded corners on all 4 corners and 2px border:
    # BorderLeft=6, BorderRight=6, BorderBottom=6, Padding*=0
    # Top height = TitleHeight(22) + TitleEdgeTop(6) + TitleEdgeBottom(4) = 32
    # Center size = 50x50 at x=6..56, y=32..82
    # Total block width = 62, height = 88
    r_out = 6
    bw = 2
    r_in = r_out - bw  # 4

    def block(prefix: str, y0: int, bg: str, border: str) -> str:
        yt = y0
        yc = y0 + 32
        yb = y0 + 82
        return f"""
  <g id="{prefix}-center">
    <rect x="6" y="{yc}" width="50" height="50" fill="{bg}"/>
  </g>
  <g id="{prefix}-topleft">
    <rect x="0" y="{yt}" width="6" height="32" fill="none"/>
    <path d="M 6,{yt} L {r_out},{yt} A {r_out},{r_out} 0 0 0 0,{yt + r_out} L 0,{yt + 32} L 6,{yt + 32} Z" fill="{border}"/>
    <path d="M 6,{yt + bw} A {r_in},{r_in} 0 0 0 {bw},{yt + r_out} L {bw},{yt + 32} L 6,{yt + 32} Z" fill="{bg}"/>
  </g>
  <g id="{prefix}-top">
    <rect x="6" y="{yt}" width="50" height="32" fill="{bg}"/>
    <rect x="6" y="{yt}" width="50" height="{bw}" fill="{border}"/>
  </g>
  <g id="{prefix}-topright">
    <rect x="56" y="{yt}" width="6" height="32" fill="none"/>
    <path d="M 56,{yt} A {r_out},{r_out} 0 0 1 62,{yt + r_out} L 62,{yt + 32} L 56,{yt + 32} Z" fill="{border}"/>
    <path d="M 56,{yt + bw} A {r_in},{r_in} 0 0 1 {62 - bw},{yt + r_out} L {62 - bw},{yt + 32} L 56,{yt + 32} Z" fill="{bg}"/>
  </g>
  <g id="{prefix}-left">
    <rect x="0" y="{yc}" width="{bw}" height="50" fill="{border}"/>
    <rect x="{bw}" y="{yc}" width="{6 - bw}" height="50" fill="{bg}"/>
  </g>
  <g id="{prefix}-right">
    <rect x="56" y="{yc}" width="{6 - bw}" height="50" fill="{bg}"/>
    <rect x="{62 - bw}" y="{yc}" width="{bw}" height="50" fill="{border}"/>
  </g>
  <g id="{prefix}-bottomleft">
    <rect x="0" y="{yb}" width="6" height="6" fill="none"/>
    <path d="M 0,{yb} L 6,{yb} L 6,{yb + 6} A {r_out},{r_out} 0 0 1 0,{yb} Z" fill="{border}"/>
    <path d="M {bw},{yb} L 6,{yb} L 6,{yb + r_in} A {r_in},{r_in} 0 0 1 {bw},{yb} Z" fill="{bg}"/>
  </g>
  <g id="{prefix}-bottom">
    <rect x="6" y="{yb}" width="50" height="{6 - bw}" fill="{bg}"/>
    <rect x="6" y="{yb + 6 - bw}" width="50" height="{bw}" fill="{border}"/>
  </g>
  <g id="{prefix}-bottomright">
    <rect x="56" y="{yb}" width="6" height="6" fill="none"/>
    <path d="M 56,{yb} L 62,{yb} A {r_out},{r_out} 0 0 1 56,{yb + 6} Z" fill="{border}"/>
    <path d="M 56,{yb} L {62 - bw},{yb} A {r_in},{r_in} 0 0 1 56,{yb + r_in} Z" fill="{bg}"/>
  </g>"""

    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="64" height="200" viewBox="0 0 64 200">
{block("decoration", 0, c["active_bg"], c["accent"])}
{block("decoration-inactive", 100, c["inactive_bg"], c["inactive_border"])}
</svg>
"""


def make_button_svg(c: dict[str, str], icon_fn) -> str:
    # 5 states horizontally: active (x=0), hover (x=24), pressed (x=48), inactive (x=72), deactivated (x=96)
    states = [
        ("active-center", 0, c["accent"], c["accent_fg"]),
        ("hover-center", 24, c["accent_hover"], c["accent_fg"]),
        ("pressed-center", 48, c["accent_pressed"], c["accent_fg"]),
        ("inactive-center", 72, c["inactive_btn_bg"], c["inactive_btn_fg"]),
        ("deactivated-center", 96, c["inactive_btn_bg"], c["inactive_btn_fg"]),
    ]
    parts = []
    for sid, ox, bg, fg in states:
        parts.append(
            f"""  <g id="{sid}">
    <rect x="{ox}" y="0" width="18" height="18" fill="none"/>
    <circle cx="{ox + 9}" cy="9" r="8" fill="{bg}"/>
    {icon_fn(ox, fg)}
  </g>"""
        )
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="120" height="18" viewBox="0 0 120 18">
{chr(10).join(parts)}
</svg>
"""


def icon_close(ox: int, fg: str) -> str:
    return (
        f'<path d="M {ox+5.5} 5.5 L {ox+12.5} 12.5 M {ox+12.5} 5.5 L {ox+5.5} 12.5" '
        f'stroke="{fg}" stroke-width="1.6" stroke-linecap="round"/>'
    )


def icon_minimize(ox: int, fg: str) -> str:
    return (
        f'<path d="M {ox+5} 10.5 L {ox+13} 10.5" '
        f'stroke="{fg}" stroke-width="1.6" stroke-linecap="round"/>'
    )


def icon_maximize(ox: int, fg: str) -> str:
    return (
        f'<rect x="{ox+5.5}" y="5.5" width="7" height="7" rx="1" '
        f'fill="none" stroke="{fg}" stroke-width="1.5"/>'
    )


def icon_restore(ox: int, fg: str) -> str:
    return (
        f'<rect x="{ox+5}" y="7" width="6" height="6" rx="0.8" fill="none" stroke="{fg}" stroke-width="1.4"/>'
        f'<path d="M {ox+7} 7 L {ox+7} 5.2 L {ox+12.8} 5.2 L {ox+12.8} 11 L {ox+11} 11" '
        f'fill="none" stroke="{fg}" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round"/>'
    )


def icon_keepabove(ox: int, fg: str) -> str:
    return (
        f'<path d="M {ox+5.5} 11 L {ox+9} 7 L {ox+12.5} 11" '
        f'fill="none" stroke="{fg}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>'
    )


def icon_keepbelow(ox: int, fg: str) -> str:
    return (
        f'<path d="M {ox+5.5} 7 L {ox+9} 11 L {ox+12.5} 7" '
        f'fill="none" stroke="{fg}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>'
    )


def icon_alldesktops(ox: int, fg: str) -> str:
    return f'<circle cx="{ox+9}" cy="9" r="2.6" fill="{fg}"/>'


def write_if_changed(path: Path, content: str) -> bool:
    """Write content atomically only if it differs from the existing file. Returns True if changed."""
    if path.exists():
        try:
            if path.read_text(encoding="utf-8") == content:
                return False
        except OSError:
            pass
    tmp_path = path.with_suffix(path.suffix + ".tmp")
    tmp_path.write_text(content, encoding="utf-8")
    os.replace(tmp_path, path)
    return True


def get_active_theme() -> str:
    """Return the currently configured KWin decoration theme string."""
    kread = shutil.which("kreadconfig6")
    if not kread:
        return ""
    try:
        res = subprocess.run(
            [kread, "--file", "kwinrc", "--group", "org.kde.kdecoration2", "--key", "theme"],
            capture_output=True,
            text=True,
            check=False,
        )
        return res.stdout.strip()
    except OSError:
        return ""


def reconfigure_kwin(active_theme: str = "") -> None:
    """Ask KWin over D-Bus to reload window decorations, forcing Aurorae SVG cache refresh."""
    qdbus = shutil.which("qdbus6")
    kwrite = shutil.which("kwriteconfig6")
    if not qdbus:
        return

    if active_theme and kwrite:
        # KWin skips recreating Aurorae decorations when the theme name is unchanged,
        # which can leave old SVG pixmaps cached. Briefly toggling the theme key forces
        # a full Aurorae reload while guaranteeing the original theme is restored.
        try:
            subprocess.run(
                [kwrite, "--file", "kwinrc", "--group", "org.kde.kdecoration2", "--key", "theme", ""],
                check=False,
            )
            subprocess.run([qdbus, "org.kde.KWin", "/KWin", "reconfigure"], check=False)
            time.sleep(0.15)
        finally:
            subprocess.run(
                [kwrite, "--file", "kwinrc", "--group", "org.kde.kdecoration2", "--key", "theme", active_theme],
                check=False,
            )
            subprocess.run([qdbus, "org.kde.KWin", "/KWin", "reconfigure"], check=False)
    else:
        subprocess.run([qdbus, "org.kde.KWin", "/KWin", "reconfigure"], check=False)


def generate_single_theme(theme_name: str, out_dir: Path) -> tuple[bool, str]:
    """Generate or update one Aurorae theme directory. Returns (changed, accent_hex)."""
    out_dir.mkdir(parents=True, exist_ok=True)
    c = read_kde_colors(theme_name)

    files: dict[str, str] = {
        "metadata.desktop": f"""[Desktop Entry]
Name={theme_name}
Comment=Dark Breeze-like Aurorae theme with accent border and round accent buttons
X-KDE-PluginInfo-Author=enricob
X-KDE-PluginInfo-EnabledByDefault=true
X-KDE-PluginInfo-License=GPL-3.0-or-later
X-KDE-PluginInfo-Name={theme_name}
X-KDE-PluginInfo-Version=1.0.0
""",
        f"{theme_name}rc": f"""[General]
ActiveTextColor={c["active_fg_rgb"]}
InactiveTextColor={c["inactive_fg_rgb"]}
Animation=0
Shadow=false
TitleAlignment=Center
TitleVerticalAlignment=Center
UseTextShadow=false

[Layout]
BorderBottom=6
BorderLeft=6
BorderRight=6
ButtonHeight=18
ButtonWidth=18
ButtonMarginTop=6
ButtonSpacing=6
ExplicitButtonSpacer=10
PaddingBottom=0
PaddingLeft=0
PaddingRight=0
PaddingTop=0
TitleBorderLeft=4
TitleBorderRight=4
TitleEdgeBottom=4
TitleEdgeBottomMaximized=4
TitleEdgeLeft=6
TitleEdgeLeftMaximized=6
TitleEdgeRight=6
TitleEdgeRightMaximized=6
TitleEdgeTop=6
TitleEdgeTopMaximized=6
TitleHeight=22
""",
        "decoration.svg": make_decoration_svg(c),
    }

    buttons = {
        "close.svg": icon_close,
        "minimize.svg": icon_minimize,
        "maximize.svg": icon_maximize,
        "restore.svg": icon_restore,
        "keepabove.svg": icon_keepabove,
        "keepbelow.svg": icon_keepbelow,
        "alldesktops.svg": icon_alldesktops,
    }
    for fname, fn in buttons.items():
        files[fname] = make_button_svg(c, fn)

    changed = False
    for fname, content in files.items():
        if write_if_changed(out_dir / fname, content):
            changed = True

    if changed:
        print(f"Tema Aurorae {theme_name} aggiornato in {out_dir} (accento: {c['accent']})")
    else:
        print(f"Tema Aurorae {theme_name} già aggiornato (accento: {c['accent']})")

    return changed, c["accent"]


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate BreezeAccent Aurorae themes from KDE colors.")
    parser.add_argument(
        "out_dir",
        nargs="?",
        type=Path,
        default=None,
        help="Output theme directory (omit to sync all managed themes)",
    )
    parser.add_argument(
        "--name",
        default=None,
        help="Aurorae theme name (default: sync all managed themes when out_dir is omitted)",
    )
    parser.add_argument(
        "--sync-all",
        action="store_true",
        help="Update all managed Aurorae themes (BreezeAccent and BreezeAnthraciteAccent)",
    )
    parser.add_argument(
        "--reconfigure",
        action="store_true",
        help="Reconfigure KWin if the active managed theme changed",
    )
    parser.add_argument(
        "--force-reconfigure",
        action="store_true",
        help="Always reconfigure KWin when --reconfigure is set and a managed theme is active",
    )
    args = parser.parse_args()

    aurorae_base = Path.home() / ".local" / "share" / "aurorae" / "themes"
    sync_all = args.sync_all or (args.out_dir is None and args.name is None)

    targets: list[tuple[str, Path]]
    if sync_all:
        targets = [(name, aurorae_base / name) for name in MANAGED_THEMES]
    else:
        theme_name = args.name or "BreezeAccent"
        out_dir = args.out_dir or (aurorae_base / theme_name)
        targets = [(theme_name, out_dir)]

    changed_themes: set[str] = set()
    for theme_name, out_dir in targets:
        changed, _ = generate_single_theme(theme_name, out_dir)
        if changed:
            changed_themes.add(f"__aurorae__svg__{theme_name}")

    if args.reconfigure:
        active_theme = get_active_theme()
        target_ids = {f"__aurorae__svg__{name}" for name, _ in targets}
        if active_theme in target_ids and (args.force_reconfigure or active_theme in changed_themes):
            reconfigure_kwin(active_theme)


if __name__ == "__main__":
    main()
