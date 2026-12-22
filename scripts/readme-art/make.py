#!/usr/bin/env python3
"""Draws the README pictures into docs/images.

    uvx --with fonttools python make.py <Schibsted Grotesk.ttf> <JetBrains Mono.ttf>

Both are the variable fonts from Google Fonts (SIL Open Font License). Text is
drawn as outlines because GitHub does not load fonts inside pictures, so change
words here, not in the .svg files. Every picture has four files: wide and narrow
(phones), light and dark.
"""
import math
import os
import sys

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../docs/images")
THEMES = {
    "light": dict(ink="#1F2328", soft="#59636E", line="#D1D9E0", card="#FFFFFF", faint="#E6EAEF",
                  key="#6E3FC9", claude="#DB5A12", codex="#0F62D6", gemini="#0E8F6E"),
    "dark": dict(ink="#F0F6FC", soft="#9198A1", line="#3D444D", card="#151B23", faint="#2A313C",
                 key="#C4A3FF", claude="#E8702A", codex="#3B82F6", gemini="#17A589"),
}
WHO = ["claude", "codex", "gemini"]
NAMES = {"claude": "Claude", "codex": "Codex", "gemini": "Gemini"}


GLYPHS = {}  # every letter shape is stored once per picture


class Face:
    def __init__(self, path, weight):
        self.id = f"{os.path.basename(path)[0].lower()}{weight}-"
        self.font = instantiateVariableFont(TTFont(path), {"wght": weight})
        self.glyphs, self.cmap = self.font.getGlyphSet(), self.font.getBestCmap()
        self.upm = self.font["head"].unitsPerEm

    def width(self, text, size, track=0):
        return sum(self.glyphs[self.cmap[ord(c)]].width for c in text) * size / self.upm + track * len(text)

    def draw(self, x, y, text, size, fill, anchor="start", track=0):
        if anchor != "start":
            x -= self.width(text, size, track) / (2 if anchor == "middle" else 1)
        at, uses, s = 0, "", size / self.upm
        for c in text:
            g, name = self.glyphs[self.cmap[ord(c)]], f"{self.id}{ord(c)}"
            if name not in GLYPHS:
                p = SVGPathPen(self.glyphs, ntos=lambda v: str(round(v)))
                g.draw(p)
                GLYPHS[name] = p.getCommands()
            if GLYPHS[name]:
                uses += f'<use href="#{name}" x="{round(at)}"/>'
            at += g.width + track * self.upm / size
        return f'<g fill="{fill}" transform="translate({x:.1f} {y:.1f}) scale({s:.5f} {-s:.5f})">{uses}</g>'


def smooth(pts):
    """A curve through the points."""
    d = f"M{pts[0][0]:.1f} {pts[0][1]:.1f}"
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        a = [p1[k] + (p2[k] - p0[k]) / 6 for k in (0, 1)]
        b = [p2[k] - (p3[k] - p1[k]) / 6 for k in (0, 1)]
        d += f"C{a[0]:.1f} {a[1]:.1f} {b[0]:.1f} {b[1]:.1f} {p2[0]:.1f} {p2[1]:.1f}"
    return d


def pen(who, x, y, w, h, color, width=2.4, cls="", style="", room=None):
    """One reviewer's mark around the box x, y, w, h. Each has its own shape.
    room is the free space beside the box; in code it keeps marks off the letters."""
    if who == "claude":  # circles it, and overshoots
        n, pts = 22, []
        for i in range(n + 1):
            a = math.radians(-125 + 392 * i / n)
            r = 1 + 0.07 * (i / n) + 0.015 * math.sin(3 * a)
            c, s, e = math.cos(a), math.sin(a), .55 if room else 1  # squarer around code
            c, s = math.copysign(abs(c) ** e, c), math.copysign(abs(s) ** e, s)
            half = w / 2 + room * .72 if room else (w / 2 + h * .32) * r
            pts.append((x + w / 2 + half * c, y + h / 2 + h * (.6 if room else .66) * r * s))
        ds = [smooth(pts)]
    elif who == "codex":  # underlines it twice
        ds = [smooth([(x - 1, y + h + 2), (x + w * .35, y + h + .6), (x + w * .7, y + h + 1.8), (x + w + 2, y + h)])]
        ds.append(smooth([(x + w * .12, y + h + 5.4), (x + w * .5, y + h + 4.4), (x + w * .9, y + h + 5)]))
    else:  # brackets it
        t, b, k = y - h * .12, y + h * 1.12, h * .3
        side = room * .42 if room else h * .42
        l, r = x - side, x + w + side
        ds = [f"M{l + k:.1f} {t:.1f}L{l:.1f} {t + .8:.1f}L{l - .6:.1f} {b:.1f}L{l + k:.1f} {b - .4:.1f}",
              f"M{r - k:.1f} {t + .4:.1f}L{r:.1f} {t:.1f}L{r + .5:.1f} {b - .6:.1f}L{r - k:.1f} {b:.1f}"]
    return "".join(f'<path class="{cls}" style="{style}" pathLength="1" d="{d}" fill="none" stroke="{color}" '
                   f'stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>' for d in ds)


def tag(who, x, y, t, delay=None, on=True):
    """The small version of a mark, used beside a finding."""
    y -= 5 if who == "codex" else 0
    out = pen(who, x, y, 13, 11, t["line"], 1.5)
    if on:
        out += pen(who, x, y, 13, 11, t[who], 2.1, *(("", "") if delay is None else ("m", f"animation-delay:{delay:.2f}s")))
    return out


CODE = [
    [("key", "async function "), ("ink", "refund(req) {")],
    [("key", "  const "), ("ink", "order = "), ("key", "await "), ("ink", "getOrder(req.body.id)")],
    [("key", "  if "), ("ink", "(order.total > 0) {")],
    [("key", "    await "), ("ink", "payments.refund(order)")],
    [("ink", "    order.refunded = true")],
    [("ink", "  }")],
    [("key", "  return "), ("ink", "{ ok: true }")],
    [("ink", "}")],
]
FOUND = [  # line, first column, length, who, finding
    (1, 22, 21, ["claude", "codex", "gemini"], ["Anyone can refund", "someone else's order"], "All three found it"),
    (4, 4, 21, ["codex", "gemini"], ["Never saved, so it can", "be refunded twice"], "Two found it"),
    (2, 5, 17, ["claude"], ["Crashes when there", "is no such order"], "One found it"),
]
# When each mark is drawn: one reviewer at a time, down the page. Only the marks
# move. The words are always there, so a picture that never plays still reads.
MARKS = [(who, line) for who in WHO for line, _, _, by, _, _ in sorted(FOUND) if who in by]
DELAY = {m: .4 + .32 * i for i, m in enumerate(MARKS)}
CSS = """<style>
.m{stroke-dasharray:1;animation:draw .55s cubic-bezier(.3,0,.2,1) backwards}
@keyframes draw{from{stroke-dashoffset:1;stroke-opacity:0}1%{stroke-opacity:1}to{stroke-dashoffset:0}}
@media (prefers-reduced-motion:reduce){.m{animation:none}}
</style>"""


def svg(w, h, body, title):
    defs = "".join(f'<path id="{k}" d="{d}"/>' for k, d in GLYPHS.items() if f"#{k}\"" in body)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}" role="img">'
            f"<title>{title}</title><defs>{defs}</defs>{body}</svg>\n")


def code_card(x, y, w, size, pitch, pad, t, F, numbers=True, motion=True):
    ch = F["mono"].width("0", size)
    h = pitch * len(CODE) + 28
    out = [f'<rect x="{x + .5}" y="{y + .5}" width="{w - 1}" height="{h}" rx="10" fill="{t["card"]}" stroke="{t["line"]}"/>']
    left = x + pad + (ch * 3 if numbers else 0)
    base = lambda i: y + 14 + pitch * i + pitch * .5 + size * .35
    for i, line in enumerate(CODE):
        if numbers:
            out.append(F["mono"].draw(x + pad, base(i), str(i + 1), size, t["soft"]))
        at = 0
        for kind, s in line:
            lead = len(s) - len(s.lstrip())
            out.append(F["mono"].draw(left + ch * (at + lead), base(i), s.strip(), size, t[kind]))
            at += len(s)
    for who in WHO:
        for line, col, n, by, _, _ in sorted(FOUND):
            if who in by:
                style = f"animation-delay:{DELAY[who, line]:.2f}s" if motion else ""
                out.append(pen(who, left + ch * col, base(line) - size * .85, ch * n, size * 1.12, t[who], 2.4,
                               "m" if motion else "", style, ch))
    return "".join(out), h


def rows(x, y, pitch, size, t, F, gap=96, motion=True):
    out = []
    for i, (line, _, _, by, text, label) in enumerate(FOUND):
        top = y + pitch * i
        g = "".join(tag(w, x + 7 + 29 * k, top + 6, t, DELAY.get((w, line)) if motion else None, w in by) for k, w in enumerate(WHO))
        for k, s in enumerate(text):
            g += F["bold"].draw(x + gap, top + size + (size * 1.24) * k, s, size, t["ink"])
        g += F["text"].draw(x + gap, top + size + size * 1.24 + size * 1.32, label, size * .86, t["soft"])
        if i:
            g += f'<path d="M{x} {top - pitch * .15:.1f}H{x + 306}" stroke="{t["line"]}"/>'
        out.append(g)
    return "".join(out)


def legend(x, y, step, t, F, size=16):
    return "".join(pen(w, x + step * i, y - size * .8, F["bold"].width(NAMES[w], size), size, t[w], 2.4)
                   + F["bold"].draw(x + step * i, y, NAMES[w], size, t["ink"]) for i, w in enumerate(WHO))


HERO = ("Three rival AI models mark up the same code: Claude circles, Codex underlines, Gemini brackets. "
        "One report sorts what they found by how many of them found it.")


def hero_wide(t, F):
    b = CSS + F["head"].draw(-2, 48, "Rival AIs check your work.", 50, t["ink"], track=-1.2)
    b += F["head"].draw(-2, 103, "You get one report.", 50, t["ink"], track=-1.2)
    b += legend(12, 158, 104, t, F, 17)
    card, h = code_card(0, 192, 476, 15, 32, 18, t, F)
    b += card + F["text"].draw(532, 158, "The report", 17, t["soft"])
    return svg(838, 192 + h + 4, b + rows(532, 200, 98, 17, t, F), HERO)


def hero_narrow(t, F):
    b = CSS
    for i, s in enumerate(["Rival AIs check", "your work. You get", "one report."]):
        b += F["head"].draw(-1, 34 + 41 * i, s, 38, t["ink"], track=-.9)
    b += legend(12, 164, 108, t, F, 18)
    card, h = code_card(0, 192, 360, 12.4, 31, 14, t, F, numbers=False)
    return svg(360, 192 + h + 326, b + card + rows(4, 192 + h + 30, 100, 18, t, F, 100), HERO)


def page(x, y, w, h, t, marks=(), ticks=False):
    """A small sheet of work. marks: (row, who)."""
    out = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="{t["card"]}" stroke="{t["line"]}" stroke-width="1.5"/>'
    n = 5
    for i in range(n):
        ly, lw = y + h * (i + .95) / (n + .9), w * [.62, .42, .56, .34, .5][i]
        lx = x + w * .2
        out += f'<rect x="{lx:.1f}" y="{ly - 2.5:.1f}" width="{lw:.1f}" height="5" rx="2.5" fill="{t["line"]}"/>'
        for row, who in marks:
            if row == i:
                out += pen(who, lx, ly - 6, lw, 11, t[who], 2.3)
    return out


def tick(x, y, c):
    return f'<path d="M{x} {y}l4 4.2l7.5 -9" fill="none" stroke="{c}" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>'


def report(x, y, w, h, t):
    out = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="{t["card"]}" stroke="{t["line"]}" stroke-width="1.5"/>'
    for i, (by, ok) in enumerate([(WHO, 1), (WHO[1:], 1), (WHO[:1], 0)]):
        ly = y + h * (i + .62) / 3.25
        for k, who in enumerate(WHO):
            out += pen(who, x + 17 + 26 * k, ly - (9 if who == "codex" else 5), 11, 10, t[who] if who in by else t["line"], 2 if who in by else 1.4)
        if ok:
            out += tick(x + w - 30, ly, t["ink"])
        else:
            out += f'<path d="M{x + w - 29} {ly - 4.5}l9 9m0 -9l-9 9" stroke="{t["soft"]}" stroke-width="2.2" stroke-linecap="round"/>'
    return out


STEPS = [("Same frozen copy", ["Your code or plan is scanned", "for secrets, then sent."]),
         ("Read separately", ["No model sees what the", "others wrote."]),
         ("Every finding checked", ["Claude checks each one. If they", "still disagree, you see both sides."])]
HOW = ("Step one: every model gets the same frozen copy of your work. Step two: each reads it separately. "
       "Step three: every finding is checked, and you get one report.")


def arrow(x, y, t, down=False):
    d = f"M{x} {y}v22m-6 -7l6 7l6 -7" if down else f"M{x} {y}h30m-7 -6l7 6l-7 6"
    return f'<path d="{d}" fill="none" stroke="{t["soft"]}" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>'


def art(i, x, y, t):
    if i == 0:
        return page(x, y, 96, 112, t)
    if i == 1:
        return "".join(page(x + 82 * k, y, 70, 112, t, m) for k, m in enumerate(
            [[(0, "claude"), (3, "claude")], [(0, "codex"), (2, "codex")], [(0, "gemini"), (2, "gemini")]]))
    return report(x, y, 150, 112, t)


def how_wide(t, F):
    b, xs = "", [2, 224, 584]
    for i, (head, lines) in enumerate(STEPS):
        b += art(i, xs[i], 4, t) + F["bold"].draw(xs[i], 151, head, 18, t["ink"])
        for k, s in enumerate(lines):
            b += F["text"].draw(xs[i], 176 + 20 * k, s, 14.5, t["soft"])
    return svg(838, 204, b + arrow(142, 60, t) + arrow(506, 60, t), HOW)


def how_narrow(t, F):
    b, y = "", 4
    for i, (head, lines) in enumerate(STEPS):
        b += art(i, 2, y, t) + F["bold"].draw(2, y + 146, head, 20, t["ink"])
        for k, s in enumerate(lines):
            b += F["text"].draw(2, y + 172 + 22 * k, s, 17, t["soft"])
        y += 238
    return svg(360, y - 34, b, HOW)


BENCH = [("Codex, once", [("codex", 50)]), ("Codex, twice", [("codex", 50), ("again", 7)]),
         ("Codex + Claude", [("codex", 50), ("claude", 22)]),
         ("All three", [("codex", 50), ("claude", 22), ("gemini", 8)])]
CHART = ("Share of 120 known bugs found: Codex once 50%, Codex twice 57%, Codex and Claude 72%, "
         "Codex, Claude and Gemini 80%.")


def bars(x, y, w, pitch, thick, t, stack, F, size):
    b = ""
    for i, (label, parts) in enumerate(BENCH):
        top, total, at = y + pitch * i, sum(p for _, p in parts), x
        ty = top - 9 if stack else top + thick / 2 + size * .35
        b += F["bold"].draw(0, ty, label, size, t["ink"])
        b += f'<rect x="{x}" y="{top}" width="{w}" height="{thick}" rx="4" fill="{t["faint"]}"/>'
        for k, (who, p) in enumerate(parts):
            pw, last = w * p / 100, k == len(parts) - 1
            r = 4 if last else 0
            c = t["codex"] if who == "again" else t[who]
            x2 = at + pw - (0 if last else 2)
            b += (f'<path d="M{at:.1f} {top}H{x2 - r:.1f}q{r} 0 {r} {r}V{top + thick - r}q0 {r} {-r} {r}H{at:.1f}z" fill="{c}"'
                  + (' fill-opacity=".55"' if who == "again" else "") + "/>")
            at += pw
        b += F["bold"].draw(x + w if stack else x + w + 14, ty, f"{total}%", size * 1.12, t["ink"], "end" if stack else "start")
    return b


def key(x, y, step, t, F, size):
    b = ""
    for i, (who, s) in enumerate([("codex", "Codex"), ("claude", "added by Claude"), ("gemini", "added by Gemini")]):
        px = x + step[i]
        b += f'<rect x="{px}" y="{y - 10}" width="11" height="11" rx="3" fill="{t[who]}"/>' + F["text"].draw(px + 18, y, s, size, t["soft"])
    return b


def bench_wide(t, F):
    return svg(838, 218, bars(158, 4, 610, 44, 24, t, False, F, 17) + key(158, 200, [0, 84, 240], t, F, 14.5), CHART)


def bench_narrow(t, F):
    return svg(360, 306, bars(0, 28, 360, 66, 22, t, True, F, 18) + key(0, 294, [0, 74, 224], t, F, 14.5), CHART)


def social(t, F):
    """1280 x 640, for the repo's social preview (Settings, General)."""
    b = f'<rect width="1280" height="640" fill="#FFFFFF"/><g transform="translate(72 66) scale(1.36)">'
    b += F["bold"].draw(0, 18, "model-crosscheck", 21, t["soft"])
    b += F["head"].draw(-2, 78, "Rival AIs check your work.", 50, t["ink"], track=-1.2)
    b += F["text"].draw(0, 112, "An LLM council for Claude Code", 21, t["soft"])
    card, _ = code_card(0, 136, 476, 14.6, 28, 18, t, F, motion=False)
    return svg(1280, 640, b + card + rows(532, 142, 84, 16.5, t, F, motion=False) + "</g>", HERO)


def main():
    sans, mono = sys.argv[1:3]
    F = dict(head=Face(sans, 750), bold=Face(sans, 600), text=Face(sans, 400), mono=Face(mono, 450))
    os.makedirs(OUT, exist_ok=True)
    for name, t in THEMES.items():
        for fig, wide, narrow in (("hero", hero_wide, hero_narrow), ("how", how_wide, how_narrow), ("bench", bench_wide, bench_narrow)):
            open(f"{OUT}/{fig}-{name}.svg", "w").write(wide(t, F))
            open(f"{OUT}/{fig}-{name}-narrow.svg", "w").write(narrow(t, F))
    if len(sys.argv) > 3:
        open(sys.argv[3], "w").write(social(THEMES["light"], F))


main()
