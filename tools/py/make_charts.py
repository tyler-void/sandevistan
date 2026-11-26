# /// script
# requires-python = ">=3.12"
# dependencies = []
# ///
"""Generates the README charts as static SVG (light + dark) into docs/img/.

    uv run tools/py/make_charts.py

Every number is a measured value from docs/findings.md (run ids in the README tables). Forms follow the data's job:
  kpi        headline numbers                -> stat tiles
  autosave   before -> after per test        -> dumbbell, one hue in two steps (validated ordinal pair)
  budget     compare magnitudes              -> ranked horizontal bars, one hue
  ideas      one bar is context, rest is data -> ranked bars, emphasis (gray context bar)
Palette: the dataviz reference palette (blue ramp; validated with validate_palette.js --ordinal in both modes).
"""
from __future__ import annotations

from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "docs" / "img"
FONT = 'system-ui, -apple-system, "Segoe UI", sans-serif'
THEMES = {
    "light": dict(surface="#ffffff", ink="#191919", ink2="#666666", grid="#e7e7e7", axis="#c2c2c2", accent="#257de0", step_lo="#84b9f3",
                  context="#c2c2c2", border="rgba(11,11,11,0.10)", good="#006c10"),
    "dark": dict(surface="#191919", ink="#efefef", ink2="#9c9c9c", grid="#303030", axis="#474747", accent="#338ced", step_lo="#1757ac",
                 context="#474747", border="rgba(255,255,255,0.10)", good="#53c556"),
}


def svg(w: int, h: int, t: dict, body: str, title: str) -> str:
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" role="img" aria-label="{title}" '
            f'font-family=\'{FONT}\'>\n<rect width="{w}" height="{h}" rx="8" fill="{t["surface"]}"/>\n'
            f'<rect x="0.5" y="0.5" width="{w - 1}" height="{h - 1}" rx="8" fill="none" stroke="{t["border"]}"/>\n{body}</svg>\n')


def bar(x: float, y: float, w: float, h: float, fill: str) -> str:
    """Horizontal bar: square at the baseline (left), 4px rounded data end (right)."""
    r = min(4.0, w / 2, h / 2)
    return (f'<path d="M{x:.1f},{y:.1f} H{x + w - r:.1f} Q{x + w:.1f},{y:.1f} {x + w:.1f},{y + r:.1f} V{y + h - r:.1f} '
            f'Q{x + w:.1f},{y + h:.1f} {x + w - r:.1f},{y + h:.1f} H{x:.1f} Z" fill="{fill}"/>\n')


def header(t: dict, title: str, sub: str) -> str:
    return (f'<text x="24" y="34" font-size="16" font-weight="600" fill="{t["ink"]}">{title}</text>\n'
            f'<text x="24" y="54" font-size="12.5" fill="{t["ink2"]}">{sub}</text>\n')


def ranked_bars(t: dict, title: str, sub: str, rows: list[tuple[str, float, str, bool]], vmax: float, ticks: list[float], unit: str) -> str:
    """rows: (name, value, value label, is_context)."""
    w, left, right, top, row_h, bar_h = 880, 300, 120, 84, 34, 16
    plot_w = w - left - right
    h = top + row_h * len(rows) + 44
    b = header(t, title, sub)
    for tk in ticks:
        x = left + plot_w * tk / vmax
        b += f'<line x1="{x:.1f}" y1="{top - 8}" x2="{x:.1f}" y2="{top + row_h * len(rows)}" stroke="{t["axis"] if tk == 0 else t["grid"]}" stroke-width="1"/>\n'
        b += f'<text x="{x:.1f}" y="{top + row_h * len(rows) + 18}" font-size="11.5" fill="{t["ink2"]}" text-anchor="middle">{tk:g}</text>\n'
    b += f'<text x="{left + plot_w}" y="{top + row_h * len(rows) + 36}" font-size="11.5" fill="{t["ink2"]}" text-anchor="end">{unit}</text>\n'
    for i, (name, v, label, ctx) in enumerate(rows):
        y = top + i * row_h + (row_h - bar_h) / 2
        bw = max(plot_w * v / vmax, 1.5)
        b += f'<text x="{left - 12}" y="{y + bar_h - 4}" font-size="12.5" fill="{t["ink"]}" text-anchor="end">{name}</text>\n'
        b += bar(left, y, bw, bar_h, t["context"] if ctx else t["accent"])
        b += f'<text x="{left + bw + 8:.1f}" y="{y + bar_h - 4}" font-size="12.5" fill="{t["ink"]}">{label}</text>\n'
    return svg(w, h, t, b, title)


def dumbbell(t: dict) -> str:
    title = "Autosave freeze, before and after the two engine fixes"
    sub = "Length of the frozen frame per autosave, in milliseconds. Saved data is byte-identical."
    rows = [("Standing still, typical", 142.5, 101.0), ("Travelling, median", 178.4, 132.4), ("Travelling, worst", 220.2, 154.8)]
    w, left, right, top, row_h, vmax = 880, 220, 60, 108, 46, 240
    plot_w = w - left - right
    h = top + row_h * len(rows) + 44
    b = header(t, title, sub)
    # legend (two series: always present)
    lx = 24
    for name, col in (("Before", t["step_lo"]), ("After (fixes A + B)", t["accent"])):
        b += f'<circle cx="{lx + 5}" cy="76" r="5" fill="{col}"/><text x="{lx + 16}" y="80" font-size="12" fill="{t["ink2"]}">{name}</text>\n'
        lx += 90
    for tk in (0, 60, 120, 180, 240):
        x = left + plot_w * tk / vmax
        b += f'<line x1="{x:.1f}" y1="{top - 10}" x2="{x:.1f}" y2="{top + row_h * len(rows)}" stroke="{t["axis"] if tk == 0 else t["grid"]}" stroke-width="1"/>\n'
        b += f'<text x="{x:.1f}" y="{top + row_h * len(rows) + 18}" font-size="11.5" fill="{t["ink2"]}" text-anchor="middle">{tk}</text>\n'
    b += f'<text x="{left + plot_w}" y="{top + row_h * len(rows) + 36}" font-size="11.5" fill="{t["ink2"]}" text-anchor="end">ms per autosave</text>\n'
    for i, (name, before, after) in enumerate(rows):
        y = top + i * row_h + row_h / 2
        xb, xa = left + plot_w * before / vmax, left + plot_w * after / vmax
        b += f'<text x="{left - 12}" y="{y + 4}" font-size="12.5" fill="{t["ink"]}" text-anchor="end">{name}</text>\n'
        b += f'<line x1="{xa:.1f}" y1="{y}" x2="{xb:.1f}" y2="{y}" stroke="{t["axis"]}" stroke-width="2" stroke-linecap="round"/>\n'
        b += f'<circle cx="{xb:.1f}" cy="{y}" r="6" fill="{t["step_lo"]}" stroke="{t["surface"]}" stroke-width="2"/>\n'
        b += f'<circle cx="{xa:.1f}" cy="{y}" r="6" fill="{t["accent"]}" stroke="{t["surface"]}" stroke-width="2"/>\n'
        b += f'<text x="{xb + 12:.1f}" y="{y + 4}" font-size="12.5" fill="{t["ink"]}">{before:.0f}</text>\n'
        b += f'<text x="{xa - 12:.1f}" y="{y + 4}" font-size="12.5" font-weight="600" fill="{t["ink"]}" text-anchor="end">{after:.0f}</text>\n'
        pct = round(100 * (after - before) / before)
        b += f'<text x="{(xa + xb) / 2:.1f}" y="{y - 10}" font-size="11.5" fill="{t["good"]}" text-anchor="middle">{pct} %</text>\n'
    return svg(w, h, t, b, title)


def kpi(t: dict) -> str:
    tiles = [("Autosave freeze", "−26 %", "178 → 132 ms, travel stress test"),
             ("Loader scratch buffer", "254 → 1.1 µs", "1 MiB zero-fill removed (fix C)"),
             ("Render ideas measured", "8", "all noise: negative results kept"),
             ("D3D12 methods hooked", "77", "634 compute shaders dumped")]
    w, h, pad, gap = 880, 132, 16, 12
    tw = (w - 2 * pad - gap * (len(tiles) - 1)) / len(tiles)
    b = ""
    for i, (label, value, sub) in enumerate(tiles):
        x = pad + i * (tw + gap)
        b += f'<rect x="{x:.1f}" y="{pad}" width="{tw:.1f}" height="{h - 2 * pad}" rx="6" fill="none" stroke="{t["grid"]}"/>\n'
        b += f'<text x="{x + 14:.1f}" y="{pad + 24}" font-size="12" fill="{t["ink2"]}">{label}</text>\n'
        b += f'<text x="{x + 14:.1f}" y="{pad + 58}" font-size="26" font-weight="600" fill="{t["ink"]}">{value}</text>\n'
        b += f'<text x="{x + 14:.1f}" y="{pad + 82}" font-size="10.5" fill="{t["ink2"]}">{sub}</text>\n'
    return svg(w, h, t, b, "Headline numbers of the project")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    budget = [("Geometry, lighting, post, UI (everything else)", 12.3, "12.3", False), ("DLSS upscaling pass", 4.2, "4.2", False),
              ("Volumetric fog", 2.0, "2.0", False), ("Screen-space reflections", 1.4, "1.4", False), ("Global illumination", 0.8, "0.8", False),
              ("Shadows (all three systems)", 0.7, "0.4-1.0", False), ("Ambient occlusion", 0.6, "0.6", False)]
    ideas = [("Needed to reach 60 fps at native resolution", 10.0, "8-12 ms needed", True),
             ("Whole fog switched off (not a fix)", 2.0, "2.0", False), ("All shadows switched off (not a fix)", 0.7, "0.4-1.0", False),
             ("Merging D3D12 barriers (fix)", 0.1, "0.04-0.15", False), ("Fog shader rewrite (fix)", 0.0, "0.0 (+/-0.07)", False),
             ("Loader fix, standing still (fix)", 0.0, "0.0", False)]
    for mode, t in THEMES.items():
        (OUT / f"kpi-{mode}.svg").write_text(kpi(t), encoding="utf-8")
        (OUT / f"autosave-{mode}.svg").write_text(dumbbell(t), encoding="utf-8")
        (OUT / f"budget-{mode}.svg").write_text(
            ranked_bars(t, "Where a 22 ms frame goes", "Crowded street, DLSS Quality. Each value is a frame-time A/B (feature on vs off), in milliseconds.",
                        budget, 14, [0, 2, 4, 6, 8, 10, 12, 14], "ms per frame"), encoding="utf-8")
        (OUT / f"ideas-{mode}.svg").write_text(
            ranked_bars(t, "What each idea is worth, against what is needed", "Frame time saved per frame, measured in-game with ABBA blocks. The gray bar is the gap, not a result.",
                        ideas, 12, [0, 2, 4, 6, 8, 10, 12], "ms per frame"), encoding="utf-8")
    print(f"written 8 files to {OUT}")


if __name__ == "__main__":
    main()
