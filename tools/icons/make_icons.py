"""Draws every mod's icon (mods/<id>/icon.png, 256x256) in one style: a tile in its category's colour, a soft
gradient, a mountain ridge, and a white line symbol with one light detail. Rewrites the icons of the mods in GLYPHS
(or the ids given); run `resteep index` afterwards (README, "Adding or changing a mod").

    uv run --with resvg-py python tools/icons/make_icons.py [id ...]

A new mod: add a line to GLYPHS (category, symbol, detail): SVG paths in a 48x48 box, strokes only.
"""
from __future__ import annotations

import sys
from pathlib import Path

import resvg_py

COLORS = {"gameplay": "#F59E42", "camera": "#F5D142", "worlds": "#5FD38D", "gear": "#A98BF5", "tools": "#4FB3F5",
          "example": "#9AA7B8"}
RIDGE = '<path d="M0 48V38l9-8 8 8 11-13 10 11 10-6v18z" fill="#0a1020" fill-opacity=".22"/>'
# id: (category, symbol, detail)
GLYPHS = {'airtime_contest': ('gameplay', '<circle cx="24" cy="28" r="14"/><path d="M20 8h8"/>', '<path d="M24 28V18"/>'),
 'bluebird.boxes': ('example', '<path d="M24 8l14 7v18l-14 7-14-7V15zM10 15l14 7 14-7"/>', '<path d="M24 22v18"/>'),
 'bluebird.lua-hat-demo': ('example',
                           '<path d="M10 34C10 20 16 14 24 14s14 6 14 20zM10 40h28"/>',
                           '<circle cx="24" cy="9" r="3.5"/>'),
 'boost': ('gameplay', '<path d="M8 14l14 10-14 10"/>', '<path d="M24 14l14 10-14 10"/>'),
 'butter': ('gameplay', '<path d="M6 14q2 14 10 16h26"/>', '<path d="M10 38h28"/>'),
 'camera_fx': ('camera',
               '<rect x="8" y="16" width="32" height="22"/><path d="M17 16l3-5h8l3 5"/>',
               '<circle cx="24" cy="27" r="6"/>'),
 'challenge-example': ('example', '<path d="M12 6v36"/>', '<path d="M12 10h26l-6 8 6 8H12"/>'),
 'checkpoint_race': ('gameplay', '<path d="M14 42V8M34 42V8"/>', '<path d="M14 14h20M14 24h20"/>'),
 'crash_log': ('tools',
               '<path d="M24 6l4 13 14-3-10 10 8 12-14-6-9 11 1-14-13-5 13-5z"/>',
               '<circle cx="24" cy="25" r="2"/>'),
 'devtools': ('tools', '<rect x="6" y="10" width="36" height="28"/>', '<path d="M13 20l6 5-6 5M24 31h9"/>'),
 'domino_playground': ('example',
                       '<rect x="8" y="12" width="12" height="28"/>',
                       '<path d="M26 17l11-4 6 27-11 4z"/>'),
 'domino_showcase': ('example',
                     '<rect x="6" y="12" width="10" height="28"/><rect x="19" y="12" width="10" height="28"/>',
                     '<rect x="32" y="12" width="10" height="28"/>'),
 'event_notify': ('tools', '<path d="M13 34V22c0-8 5-12 11-12s11 4 11 12v12l4 4H9z"/>', '<path d="M20 43h8"/>'),
 'example-animation': ('example', '<rect x="6" y="10" width="36" height="28"/>', '<path d="M18 10v28M30 10v28"/>'),
 'example_script': ('example', '<path d="M18 14L8 24l10 10M30 14l10 10-10 10"/>', '<path d="M27 10l-6 28"/>'),
 'fpv_drone': ('gameplay',
               '<circle cx="10" cy="10" r="5"/><circle cx="38" cy="10" r="5"/><circle cx="10" cy="38" r="5"/><circle '
               'cx="38" cy="38" r="5"/><path d="M14 14l5 5M34 14l-5 5M14 34l5-5M34 34l-5-5"/>',
               '<rect x="19" y="19" width="10" height="10"/>'),
 'framestep': ('tools', '<path d="M9 12v24M21 12v24"/>', '<path d="M33 12l10 12-10 12z"/>'),
 'golden_hour': ('camera', '<path d="M4 38h40M12 38a12 12 0 0 1 24 0"/>', '<path d="M24 10v6M8 20l4 4M40 20l-4 4"/>'),
 'gopro_stabilized': ('camera',
                      '<rect x="11" y="13" width="26" height="22"/><circle cx="24" cy="24" r="5"/>',
                      '<path d="M2 24h6M40 24h6"/>'),
 'helicopter': ('gameplay',
                '<ellipse cx="22" cy="28" rx="12" ry="9"/><path d="M34 27h10M12 41h20"/>',
                '<path d="M6 12h32M22 12v7"/>'),
 'hello-config': ('example',
                  '<path d="M8 14h32M8 24h32M8 34h32"/>',
                  '<circle cx="17" cy="14" r="3.5"/><circle cx="31" cy="24" r="3.5"/><circle cx="21" cy="34" '
                  'r="3.5"/>'),
 'markers': ('tools', '<circle cx="24" cy="24" r="16"/>', '<circle cx="24" cy="24" r="5"/>'),
 'physics_playground': ('gameplay', '<path d="M4 24l40 18"/>', '<circle cx="16" cy="13" r="6"/>'),
 'resteep_hill': ('worlds', '<path d="M3 40C13 12 35 12 45 40z"/>', '<circle cx="37" cy="10" r="3"/>'),
 'resteep_mountains': ('worlds', '<path d="M3 40l13-24 8 13 8-18 13 29z"/>', '<path d="M27 20l5-8 5 8"/>'),
 'resteep_park': ('worlds', '<path d="M9 42V24l15-13 15 13v18z"/>', '<path d="M20 42V31h8v11"/>'),
 'rider-colors': ('gear',
                  '<path d="M24 6S11 21 11 30a13 13 0 0 0 26 0C37 21 24 6 24 6z"/>',
                  '<path d="M18 30a6 6 0 0 0 5 6"/>'),
 'speedometer': ('tools', '<path d="M7 36a17 17 0 1 1 34 0"/>', '<path d="M24 32l9-12"/>'),
 'world_editor': ('gameplay',
                  '<path d="M24 14l14 8v16l-14 8-14-8V22zM10 22l14 8 14-8"/>',
                  '<path d="M24 30V5M19 10l5-5 5 5"/>'),
 'yard_sale': ('gameplay',
               '<path d="M11 22c0-10 5-14 13-14s13 4 13 14c0 4-2 6-4 7v8H15v-8c-2-1-4-3-4-7z"/>',
               '<circle cx="19" cy="22" r="3"/><circle cx="29" cy="22" r="3"/>')}


def mix(a: str, b: str, t: float) -> str:
    x = [int(a[i:i + 2], 16) for i in (1, 3, 5)]
    y = [int(b[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02x%02x%02x" % tuple(round(p + (q - p) * t) for p, q in zip(x, y))


def svg(category: str, symbol: str, detail: str) -> str:
    c = COLORS[category]
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="256" height="256">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{mix(c, "#ffffff", .25)}"/>
<stop offset="1" stop-color="{mix(c, "#1a1f4a", .45)}"/></linearGradient>
<clipPath id="r"><rect width="48" height="48" rx="11"/></clipPath>
<filter id="s" x="-20%" y="-20%" width="140%" height="150%"><feDropShadow dx="0" dy="1.2" stdDeviation="1"
 flood-color="#000" flood-opacity=".35"/></filter></defs>
<rect width="48" height="48" rx="11" fill="url(#g)"/><g clip-path="url(#r)">{RIDGE}</g>
<g transform="translate(7 5) scale(.72)" fill="none" stroke="#fff" stroke-width="3.2" stroke-linejoin="round"
 stroke-linecap="round" filter="url(#s)">{symbol}<g stroke="#fff6c4">{detail}</g></g></svg>"""


def main(ids: list[str]) -> None:
    mods = Path(__file__).resolve().parents[2] / "mods"
    for i in ids or GLYPHS:
        if i not in GLYPHS or not (mods / i).is_dir():
            print("skipped:", i)
            continue
        (mods / i / "icon.png").write_bytes(resvg_py.svg_to_bytes(svg_string=svg(*GLYPHS[i]), width=256, height=256))
        print("icon", i)


if __name__ == "__main__":
    main(sys.argv[1:])
