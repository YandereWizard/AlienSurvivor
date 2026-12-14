#!/usr/bin/env python3
"""Hard-edged cartoon sprites for tower-defense elites, the tank, the runner, and the boss.

Pixels are filled with analytic shapes and a solid navy outline. Alpha is only
0 or 255, so the frames have no blur and no fringe. Feet stay on one baseline
while the body bobs, and every part overlaps so the silhouette is one piece.
"""

from __future__ import annotations

import os
from collections import deque

from PIL import Image, ImageDraw

NAVY = (37, 53, 76, 255)
CREAM = (244, 232, 209, 255)
GOLD = (243, 199, 94, 255)
GOLD_DEEP = (196, 140, 48, 255)
TEAL = (81, 191, 180, 255)
CORAL = (239, 118, 94, 255)
WHITE = (255, 250, 242, 255)

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
ART = os.path.join(ROOT, "art", "characters")


class Canvas:
    def __init__(self, w: int, h: int, foot: int) -> None:
        self.w = w
        self.h = h
        self.foot = foot  # lowest occupied row is foot - 1
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.mask = bytearray(w * h)

    def _i(self, x: int, y: int) -> int:
        return y * self.w + x

    def inside(self, x: int, y: int) -> bool:
        return 0 <= x < self.w and 0 <= y < self.foot and 0 <= y < self.h

    def put(self, x: int, y: int, color: tuple) -> None:
        if not self.inside(x, y):
            return
        self.img.putpixel((x, y), color)
        self.mask[self._i(x, y)] = 1

    def filled(self, x: int, y: int) -> bool:
        if not (0 <= x < self.w and 0 <= y < self.h):
            return False
        return self.mask[self._i(x, y)] == 1

    def ellipse(self, cx: float, cy: float, rx: float, ry: float, color: tuple) -> None:
        if rx < 0.5 or ry < 0.5:
            return
        x0 = int(cx - rx) - 1
        x1 = int(cx + rx) + 2
        y0 = int(cy - ry) - 1
        y1 = int(cy + ry) + 2
        inv_x = 1.0 / (rx * rx)
        inv_y = 1.0 / (ry * ry)
        for y in range(y0, y1):
            dy = y + 0.5 - cy
            yy = dy * dy * inv_y
            if yy > 1.0:
                continue
            for x in range(x0, x1):
                dx = x + 0.5 - cx
                if dx * dx * inv_x + yy <= 1.0:
                    self.put(x, y, color)

    def ring(self, cx: float, cy: float, r_out: float, r_in: float, color: tuple) -> None:
        x0 = int(cx - r_out) - 1
        x1 = int(cx + r_out) + 2
        y0 = int(cy - r_out) - 1
        y1 = int(cy + r_out) + 2
        outer = r_out * r_out
        inner = r_in * r_in
        for y in range(y0, y1):
            dy = y + 0.5 - cy
            for x in range(x0, x1):
                dx = x + 0.5 - cx
                d = dx * dx + dy * dy
                if inner <= d <= outer:
                    self.put(x, y, color)

    def rect(self, x: int, y: int, w: int, h: int, color: tuple) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, color)

    def polygon(self, pts: list[tuple[float, float]], color: tuple) -> None:
        if len(pts) < 3:
            return
        ys = [p[1] for p in pts]
        y0 = max(int(min(ys)), 0)
        y1 = min(int(max(ys)) + 1, self.foot)
        for y in range(y0, y1):
            hits: list[float] = []
            for i, a in enumerate(pts):
                b = pts[(i + 1) % len(pts)]
                y_a, y_b = a[1], b[1]
                if (y_a <= y < y_b) or (y_b <= y < y_a):
                    t = (y + 0.5 - y_a) / (y_b - y_a)
                    hits.append(a[0] + (b[0] - a[0]) * t)
            hits.sort()
            pair = 0
            while pair + 1 < len(hits):
                x_start = int(hits[pair])
                x_end = int(hits[pair + 1]) + 1
                for x in range(x_start, x_end):
                    self.put(x, y, color)
                pair += 2

    def line(self, x0: float, y0: float, x1: float, y1: float, rad: int, color: tuple) -> None:
        steps = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(steps + 1):
            t = i / max(steps, 1)
            self.ellipse(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, rad, rad, color)

    def sole(self, spans: list[tuple[int, int]]) -> None:
        y = self.foot - 1
        for x0, x1 in spans:
            for x in range(x0, x1):
                self.put(x, y, NAVY)
                if y - 1 >= 0:
                    self.put(x, y - 1, NAVY)

    def outline(self, radius: int = 2) -> None:
        add: list[tuple[int, int]] = []
        for y in range(self.h):
            row = y * self.w
            for x in range(self.w):
                if self.mask[row + x]:
                    continue
                if y >= self.foot:
                    continue
                found = False
                for dy in range(-radius, radius + 1):
                    yy = y + dy
                    if yy < 0 or yy >= self.h or yy >= self.foot:
                        continue
                    for dx in range(-radius, radius + 1):
                        if max(abs(dx), abs(dy)) > radius or (dx == 0 and dy == 0):
                            continue
                        xx = x + dx
                        if 0 <= xx < self.w and self.mask[yy * self.w + xx]:
                            found = True
                            break
                    if found:
                        break
                if found:
                    add.append((x, y))
        for x, y in add:
            self.put(x, y, NAVY)

    def components(self) -> int:
        seen = bytearray(self.w * self.h)
        n = 0
        for y in range(self.h):
            for x in range(self.w):
                i = self._i(x, y)
                if not self.mask[i] or seen[i]:
                    continue
                n += 1
                q = deque([(x, y)])
                seen[i] = 1
                while q:
                    cx, cy = q.popleft()
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if not self.inside(nx, ny) and not (0 <= nx < self.w and 0 <= ny < self.h):
                            continue
                        if not (0 <= nx < self.w and 0 <= ny < self.h):
                            continue
                        j = self._i(nx, ny)
                        if self.mask[j] and not seen[j]:
                            seen[j] = 1
                            q.append((nx, ny))
        return n

    def lowest(self) -> int:
        for y in range(self.h - 1, -1, -1):
            row = y * self.w
            for x in range(self.w):
                if self.mask[row + x]:
                    return y
        return -1

    def opaque_bounds(self) -> tuple[int, int, int, int, int]:
        min_x, min_y, max_x, max_y = self.w, self.h, 0, 0
        count = 0
        for y in range(self.h):
            row = y * self.w
            for x in range(self.w):
                if self.mask[row + x]:
                    count += 1
                    if x < min_x:
                        min_x = x
                    if y < min_y:
                        min_y = y
                    if x > max_x:
                        max_x = x
                    if y > max_y:
                        max_y = y
        return min_x, min_y, max_x, max_y, count


def crown(c: Canvas, cx: int, head_top: int, scale: float = 1.0) -> None:
    """Fat three-point crown. The band sits down into the head, so it cannot float."""
    w = int(46 * scale)
    peak_h = int(26 * scale)
    band = max(8, int(9 * scale))
    # head_top is already bobbed with the body. Pull the band 12px into the head.
    base_y = head_top + 12
    x0 = int(cx - w / 2)
    c.rect(x0, base_y, w, band, GOLD)
    c.rect(x0, base_y + band - 4, w, 4, GOLD_DEEP)
    peak_w = max(12, int(14 * scale))
    gap = max(2, (w - 3 * peak_w) // 2)
    for i in range(3):
        px = x0 + i * (peak_w + (gap // 2))
        c.polygon(
            [
                (px, base_y + 3),
                (px + peak_w / 2, base_y - peak_h),
                (px + peak_w, base_y + 3),
            ],
            GOLD,
        )
        c.ellipse(px + peak_w / 2, base_y - peak_h + 3, 3.6 * scale, 3.6 * scale, CREAM)
    c.ellipse(cx, base_y + band * 0.45, 4.0 * scale, 4.0 * scale, CORAL)


def boots(c: Canvas, cx: int, color: tuple, bob_unused: int = 0) -> list[tuple[int, int]]:
    """Planted boots. Bottoms are reinforced onto the foot row. Returns sole spans."""
    del bob_unused
    pairs = ((cx - 20, cx + 20),)
    spans = []
    for bx in pairs:
        left, right = bx
        for foot_x in (left, right):
            c.ellipse(foot_x, c.foot - 14, 15, 11, color)
            c.ellipse(foot_x, c.foot - 16, 11, 7, _lighten(color))
            c.rect(foot_x - 8, c.foot - 28, 16, 12, color)
        spans.append((left - 16, left + 16))
        spans.append((right - 16, right + 16))
    return spans


def legs(c: Canvas, cx: int, body_bottom: int, color: tuple, spread: int = 20) -> None:
    boot_top = c.foot - 26
    top = min(body_bottom, boot_top - 6)
    for foot_x in (cx - spread, cx + spread):
        c.rect(foot_x - 9, top, 18, boot_top - top + 10, color)


def face_angry(c: Canvas, cx: int, cy: int, scale: float = 1.0) -> None:
    s = scale
    eye_dx = int(16 * s)
    eye_y = cy - int(2 * s)
    for side in (-1, 1):
        ex = cx + side * eye_dx
        c.ellipse(ex, eye_y, 8 * s, 9 * s, CREAM)
        c.ellipse(ex + side * 1.5, eye_y + 1, 3.4 * s, 4.2 * s, NAVY)
        c.ellipse(ex + side * 2.4, eye_y - 1.5, 1.4 * s, 1.4 * s, WHITE)
        # Angry brow: the inner end sits lower than the outer end.
        c.line(ex - side * 9 * s, eye_y - 12 * s, ex + side * 8 * s, eye_y - 3 * s, max(2, int(2.4 * s)), NAVY)
    c.ellipse(cx, cy + int(16 * s), 12 * s, 8 * s, NAVY)
    c.ellipse(cx, cy + int(14 * s), 8 * s, 4 * s, (90, 36, 48, 255))
    for i in range(-2, 3):
        c.rect(cx + int(i * 5 * s) - 2, cy + int(13 * s), 3, int(5 * s), CREAM)


def face_small(c: Canvas, cx: int, cy: int) -> None:
    for side in (-1, 1):
        ex = cx + side * 12
        c.ellipse(ex, cy, 5.5, 6.5, CREAM)
        c.ellipse(ex + side, cy + 1, 2.4, 3.0, NAVY)
        c.line(ex - side * 6, cy - 9, ex + side * 5, cy - 3, 2, NAVY)
    c.ellipse(cx, cy + 12, 7, 4.5, NAVY)


def _lighten(color: tuple) -> tuple:
    return tuple(min(255, int(v + (255 - v) * 0.35)) if i < 3 else v for i, v in enumerate(color))


def _darken(color: tuple) -> tuple:
    return tuple(int(v * 0.72) if i < 3 else v for i, v in enumerate(color))


def body_shade(c: Canvas, cx: float, cy: float, rx: float, ry: float, color: tuple) -> None:
    # A small highlight and a low belly shade. Kept smaller than the body so it
    # does not read as a second floating shape.
    c.ellipse(cx - rx * 0.34, cy - ry * 0.36, max(6, rx * 0.26), max(5, ry * 0.18), _lighten(color))
    c.ellipse(cx + rx * 0.08, cy + ry * 0.38, max(8, rx * 0.32), max(5, ry * 0.18), _darken(color))


def finish(c: Canvas, spans: list[tuple[int, int]]) -> Image.Image:
    c.sole(spans)
    c.outline(2)
    # Sole again so the outline cannot erase the contact row.
    c.sole(spans)
    return c.img


def save_frames(folder: str, frames: list[Image.Image]) -> None:
    path = os.path.join(ART, folder)
    os.makedirs(path, exist_ok=True)
    for i, img in enumerate(frames):
        img.save(os.path.join(path, f"run_{i}.png"))


def elite_shield(frame: int) -> Image.Image:
    bob = (0, 2, 5, 6, 3, 1)[frame]
    squash = 4 if bob == 0 else 0
    c = Canvas(160, 184, 176)
    body = (96, 176, 92, 255)
    metal = (186, 198, 210, 255)
    cx, cy = 80, 112 - bob
    rx, ry = 44 + squash, 40 - squash // 2
    spans = boots(c, cx, (72, 86, 64, 255))
    legs(c, cx, int(cy + ry * 0.55), (70, 120, 68, 255))
    c.ellipse(cx, cy, rx, ry, body)
    body_shade(c, cx, cy, rx, ry, body)
    # Shield overlaps the front of the body (right side, the facing side).
    c.ellipse(cx + 30, cy + 6, 24, 32, metal)
    c.ellipse(cx + 30, cy + 8, 16, 24, (214, 224, 232, 255))
    c.ellipse(cx + 30, cy + 4, 6, 8, GOLD)
    c.line(cx + 30, cy - 16, cx + 30, cy + 28, 2, NAVY)
    c.line(cx + 16, cy + 6, cx + 44, cy + 6, 2, NAVY)
    # Arm holding the shield, overlapping both body and shield.
    c.ellipse(cx + 18, cy + 10, 12, 10, (78, 150, 74, 255))
    face_small(c, cx - 6, cy - 2)
    crown(c, cx - 2, int(cy - ry), 1.05)
    return finish(c, spans)


def elite_burst(frame: int) -> Image.Image:
    bob = (0, 3, 6, 4, 1, 0)[frame]
    lean = 6
    c = Canvas(168, 184, 176)
    body = (232, 96, 64, 255)
    cx, cy = 96 + lean, 114 - bob
    rx, ry = 36, 40
    spans = boots(c, 92, (120, 64, 48, 255))
    legs(c, 92, int(cy + ry * 0.45), (176, 72, 52, 255))
    # Three speed bars. The right end is buried in the body on every frame.
    for i, length in enumerate((38, 28, 18)):
        y = int(cy - 16 + i * 13)
        c.rect(int(cx - rx - length + 18), y, length, 7, GOLD if i != 1 else CREAM)
    c.ellipse(cx, cy, rx, ry, body)
    body_shade(c, cx, cy, rx, ry, body)
    face_small(c, cx + 2, cy - 4)
    crown(c, cx, int(cy - ry), 1.0)
    return finish(c, spans)


def elite_split(frame: int) -> Image.Image:
    bob = (0, 2, 4, 5, 2, 0)[frame]
    c = Canvas(176, 188, 180)
    grape = (154, 84, 196, 255)
    cx, cy = 88, 116 - bob
    spans = boots(c, cx, (96, 58, 120, 255))
    legs(c, cx, int(cy + 18), (120, 64, 150, 255))
    # A bunch: side grapes and a top grape, then the face grape in front.
    c.ellipse(cx - 28, cy - 6, 24, 22, _darken(grape))
    c.ellipse(cx + 28, cy - 4, 24, 22, _darken(grape))
    c.ellipse(cx, cy + 18, 28, 24, grape)
    c.ellipse(cx, cy - 18, 30, 28, grape)
    body_shade(c, cx, cy - 16, 26, 22, grape)
    c.line(cx - 6, cy - 36, cx + 6, cy + 6, 2, NAVY)
    c.line(cx + 4, cy - 20, cx + 14, cy - 2, 2, CREAM)
    face_small(c, cx, cy - 18)
    crown(c, cx, int(cy - 46), 1.05)
    return finish(c, spans)


def elite_aura(frame: int) -> Image.Image:
    bob = (0, 2, 4, 5, 3, 1)[frame]
    c = Canvas(168, 196, 188)
    body = (72, 146, 214, 255)
    cx, cy = 84, 124 - bob
    rx, ry = 40, 38
    # Halo overlaps the top of the head. Drawn first so the body and crown sit on it.
    c.ring(cx, cy - ry + 6, 30, 20, GOLD)
    c.ring(cx, cy - ry + 6, 24, 21, CREAM)
    spans = boots(c, cx, (48, 96, 140, 255))
    legs(c, cx, int(cy + ry * 0.5), (52, 110, 168, 255))
    c.ellipse(cx, cy, rx, ry, body)
    body_shade(c, cx, cy, rx, ry, body)
    face_small(c, cx, cy - 2)
    crown(c, cx, int(cy - ry), 0.95)
    return finish(c, spans)


def bruiser(frame: int) -> Image.Image:
    bob = (0, 1, 3, 4, 2, 0)[frame]
    squash = 4 if bob <= 1 else 0
    c = Canvas(200, 200, 192)
    melon = (228, 176, 64, 255)
    cx, cy = 100, 118 - bob
    rx, ry = 62 + squash, 48 - squash // 3
    for foot_x in (cx - 32, cx + 32):
        c.ellipse(foot_x, c.foot - 14, 18, 12, (140, 96, 40, 255))
        c.ellipse(foot_x, c.foot - 16, 12, 7, (176, 124, 52, 255))
        c.rect(foot_x - 10, c.foot - 32, 20, 16, (160, 110, 48, 255))
    spans = [(cx - 52, cx - 12), (cx + 12, cx + 52)]
    legs(c, cx, int(cy + ry * 0.45), (176, 124, 48, 255), 32)
    c.ellipse(cx, cy, rx, ry, melon)
    # Rind stripes stay off the face, on the side thirds.
    for dx in (-40, 40):
        c.line(cx + dx, cy - 24, cx + dx, cy + 28, 4, (186, 128, 36, 255))
    body_shade(c, cx, cy, rx, ry, melon)
    face_small(c, cx, cy - 2)
    return finish(c, spans)


def runner(frame: int) -> Image.Image:
    bob = (0, 3, 6, 4, 1, 0)[frame]
    lean = 8
    c = Canvas(112, 148, 140)
    lemon = (236, 208, 72, 255)
    cx, cy = 64 + lean, 86 - bob
    rx, ry = 22, 30
    # Small boots, still planted on the same row.
    for foot_x in (48, 74):
        c.ellipse(foot_x, c.foot - 12, 11, 9, (176, 140, 40, 255))
        c.rect(foot_x - 5, c.foot - 24, 10, 12, (196, 156, 48, 255))
    spans = [(36, 60), (62, 86)]
    for foot_x in (48, 74):
        c.rect(foot_x - 5, int(cy + ry * 0.15), 10, c.foot - 18 - int(cy + ry * 0.15), (196, 160, 48, 255))
    # Pointed nose overlaps the body.
    c.polygon([(cx + rx - 6, cy - 10), (cx + rx + 16, cy + 2), (cx + rx - 6, cy + 12)], lemon)
    c.ellipse(cx, cy, rx, ry, lemon)
    body_shade(c, cx, cy, rx, ry, lemon)
    for side in (-1, 1):
        ex = cx - 2 + side * 7
        c.ellipse(ex, cy - 2, 4.2, 5.0, CREAM)
        c.ellipse(ex + side, cy - 1, 1.8, 2.2, NAVY)
        c.line(ex - side * 4, cy - 8, ex + side * 3, cy - 3, 2, NAVY)
    return finish(c, spans)


def boss(frame: int) -> Image.Image:
    bob = (0, 2, 4, 5, 3, 1)[frame]
    c = Canvas(240, 256, 248)
    grape = (118, 52, 158, 255)
    cx, cy = 120, 150 - bob
    spans_boot = []
    for foot_x in (cx - 36, cx + 36):
        c.ellipse(foot_x, c.foot - 16, 22, 14, (72, 40, 96, 255))
        c.ellipse(foot_x, c.foot - 18, 14, 8, (96, 58, 120, 255))
        c.rect(foot_x - 10, c.foot - 36, 20, 18, (84, 46, 110, 255))
        spans_boot.append((foot_x - 24, foot_x + 24))
    for foot_x in (cx - 36, cx + 36):
        c.rect(foot_x - 9, int(cy + 30), 18, c.foot - 30 - int(cy + 30), (96, 48, 128, 255))
    swing = (0, 3, 6, 4, 2, 0)[frame]
    # Cluster first, then arms in front so the fists read, still overlapping the body.
    c.ellipse(cx - 46, cy + 10, 38, 34, _darken(grape))
    c.ellipse(cx + 48, cy + 8, 38, 34, _darken(grape))
    c.ellipse(cx, cy + 30, 46, 32, grape)
    c.ellipse(cx, cy - 4, 52, 48, grape)
    body_shade(c, cx, cy - 2, 44, 38, grape)
    c.ellipse(cx - 62, cy + 16 + swing, 26, 14, (96, 44, 130, 255))
    c.ellipse(cx + 64, cy + 12 - swing, 26, 14, (96, 44, 130, 255))
    c.ellipse(cx - 86, cy + 22 + swing, 14, 12, (168, 96, 186, 255))
    c.ellipse(cx + 88, cy + 18 - swing, 14, 12, (168, 96, 186, 255))
    face_angry(c, cx, cy - 6, 1.2)
    crown(c, cx, int(cy - 52), 1.35)
    return finish(c, spans_boot)


SPECS = {
    "td_shield": elite_shield,
    "td_burst": elite_burst,
    "td_split": elite_split,
    "td_aura": elite_aura,
    "td_bruiser": bruiser,
    "td_runner": runner,
    "td_boss": boss,
}


def qa(folder: str, frames: list[Image.Image]) -> list[str]:
    errors: list[str] = []
    lows = []
    counts = []
    heights = []
    for i, img in enumerate(frames):
        w, h = img.size
        pixels = img.load()
        mask = bytearray(w * h)
        partial = 0
        for y in range(h):
            for x in range(w):
                r, g, b, a = pixels[x, y]
                if a == 0:
                    continue
                if a != 255:
                    partial += 1
                mask[y * w + x] = 1
        if partial:
            errors.append(f"{folder} frame {i} has {partial} fringe pixels")
        # Connectivity.
        seen = bytearray(w * h)
        comps = 0
        for y in range(h):
            for x in range(w):
                i0 = y * w + x
                if not mask[i0] or seen[i0]:
                    continue
                comps += 1
                q = deque([(x, y)])
                seen[i0] = 1
                while q:
                    cx, cy = q.popleft()
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h:
                            j = ny * w + nx
                            if mask[j] and not seen[j]:
                                seen[j] = 1
                                q.append((nx, ny))
        if comps != 1:
            errors.append(f"{folder} frame {i} has {comps} pieces")
        low = -1
        high = h
        count = 0
        for y in range(h):
            if any(mask[y * w + x] for x in range(w)):
                if high == h:
                    high = y
                low = y
                count += sum(mask[y * w + x] for x in range(w))
        lows.append(low)
        counts.append(count)
        heights.append(low - high + 1 if low >= 0 else 0)
        # Ground row should be a solid run, not a single speck.
        if low >= 0:
            run = sum(mask[low * w + x] for x in range(w))
            if run < 8:
                errors.append(f"{folder} frame {i} ground contact is only {run}px")
    if len(set(lows)) != 1:
        errors.append(f"{folder} feet move across frames: {lows}")
    if counts and max(counts) > min(counts) * 1.18:
        errors.append(f"{folder} opaque count swings {min(counts)}-{max(counts)}")
    if heights and max(heights) - min(heights) > 14:
        errors.append(f"{folder} height swings {heights}")
    return errors


def contact_sheet(name: str, frames: list[Image.Image]) -> None:
    w, h = frames[0].size
    sheet = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    checker = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(checker)
    for y in range(0, h, 8):
        for x in range(0, w * len(frames), 8):
            if ((x // 8) + (y // 8)) % 2 == 0:
                draw.rectangle([x, y, x + 8, y + 8], fill=(220, 224, 230, 255))
            else:
                draw.rectangle([x, y, x + 8, y + 8], fill=(180, 186, 196, 255))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i * w, 0), frame)
    checker.alpha_composite(sheet)
    # Foot line.
    low = 0
    px = frames[0].load()
    fw, fh = frames[0].size
    for y in range(fh - 1, -1, -1):
        if any(px[x, y][3] for x in range(fw)):
            low = y
            break
    draw = ImageDraw.Draw(checker)
    draw.line([(0, low), (w * len(frames), low)], fill=(220, 40, 40, 255))
    out = os.path.join("/tmp/td_art_qa")
    os.makedirs(out, exist_ok=True)
    checker.save(os.path.join(out, f"{name}.png"))


def measure(folder: str) -> None:
    path = os.path.join(ART, folder, "run_0.png")
    img = Image.open(path)
    px = img.load()
    w, h = img.size
    top, bot = h, 0
    for y in range(h):
        if any(px[x, y][3] for x in range(w)):
            top = min(top, y)
            bot = max(bot, y)
    print(f"{folder}: canvas {w}x{h} opaque {bot - top + 1}px top {top} foot {bot}")


def main() -> None:
    problems: list[str] = []
    for folder, builder in SPECS.items():
        frames = [builder(i) for i in range(6)]
        problems.extend(qa(folder, frames))
        save_frames(folder, frames)
        contact_sheet(folder, frames)
        measure(folder)
    if problems:
        print("QA FAIL")
        for line in problems:
            print(" -", line)
        raise SystemExit(1)
    print("QA PASS", len(SPECS) * 6, "frames")


if __name__ == "__main__":
    main()
