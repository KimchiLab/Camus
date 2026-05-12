#!/usr/bin/env python3
"""
plot_boris_vs_dlc_ethograms.py
------------------------------
Per-video timeline figure: BORIS ground truth vs DLC predictions
for each of 5 Feed rules and 5 Drink rules (static anchor).

Each row is colored framewise:
    black = TP (BORIS=1, DLC=1)
    red   = FP (BORIS=0, DLC=1)
    blue  = FN (BORIS=1, DLC=0)
    light = TN (both 0)

Top "BORIS GT" row shows the ground truth alone (black on light).
One PNG per video.

Run:
    python plot_boris_vs_dlc_ethograms.py
"""
from __future__ import annotations

import math
import platform
import re
from pathlib import Path
from typing import List, Tuple

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from matplotlib.patches import Patch

# ============================== CONFIG ==============================
if platform.system() == "Windows":
    _BASE = Path(r"\\fsmresfiles\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus")
else:  # macOS / Linux
    _BASE = Path("/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus")

BORIS_DIR = _BASE / "ManualAnnotation" / "BORIS Manual Annotation Files"
DATACAMUS_DIR = _BASE / "DataCamus"
OUT_DIR = BORIS_DIR / "BORIS_vs_DLC_Ethograms_FIXED_ANCHOR"
OUT_DIR.mkdir(parents=True, exist_ok=True)

FPS_DEFAULT = 30.0
P_THRESH = 0.90
FILL_GAP_S = 0.15
MIN_BOUT_S = 0.25
ANCHOR_MIN_COVERAGE_FRAMES = 100
DPI = 200
# ====================================================================


# -------------------------- DLC helpers --------------------------
def read_dlc(p: Path) -> pd.DataFrame:
    return pd.read_csv(p, header=[0, 1, 2])


def dlc_get_xy(df: pd.DataFrame, parts: List[str], p_thr: float):
    Xs, Ys = [], []
    n = len(df)
    for bp in parts:
        try:
            x = df.xs((bp, "x"), axis=1, level=[1, 2]).to_numpy().squeeze()
            y = df.xs((bp, "y"), axis=1, level=[1, 2]).to_numpy().squeeze()
            p = df.xs((bp, "likelihood"), axis=1, level=[1, 2]).to_numpy().squeeze()
        except Exception:
            x = np.full(n, np.nan); y = np.full(n, np.nan); p = np.full(n, -np.inf)
        m = p >= p_thr
        Xs.append(np.where(m, x, np.nan))
        Ys.append(np.where(m, y, np.nan))
    X = np.vstack(Xs).T
    Y = np.vstack(Ys).T
    with np.errstate(all="ignore"):
        return np.nanmedian(X, axis=1), np.nanmedian(Y, axis=1)


def static_anchor(df, parts, p_thr, n_frames) -> Tuple[np.ndarray, np.ndarray]:
    x, y = dlc_get_xy(df, parts, p_thr)
    v = np.isfinite(x) & np.isfinite(y)
    if v.sum() < ANCHOR_MIN_COVERAGE_FRAMES:
        return x, y  # graceful fallback to dynamic
    return (np.full(n_frames, float(np.nanmedian(x[v]))),
            np.full(n_frames, float(np.nanmedian(y[v]))))


def _fill_gaps(b, k):
    b = b.astype(bool).copy(); n = len(b)
    if k <= 0: return b
    i = 0
    while i < n:
        if not b[i]:
            j = i
            while j < n and not b[j]: j += 1
            if (i - 1 >= 0 and b[i - 1]) and (j < n and b[j]) and (j - i) <= k:
                b[i:j] = True
            i = j
        else:
            i += 1
    return b


def _drop_short(b, k):
    b = b.astype(bool).copy(); n = len(b)
    if k <= 1: return b
    i = 0
    while i < n:
        if b[i]:
            j = i
            while j < n and b[j]: j += 1
            if (j - i) < k: b[i:j] = False
            i = j
        else:
            i += 1
    return b


def postproc(b, fps, dwell_s=0.0):
    return _drop_short(_fill_gaps(b, int(round(FILL_GAP_S * fps))),
                       max(int(round(MIN_BOUT_S * fps)),
                           int(round(dwell_s * fps))))


# -------------------------- BORIS helpers --------------------------
def read_boris(p):
    df = pd.read_csv(p)
    return df.loc[:, ~df.columns.astype(str).str.contains(r"^Unnamed", regex=True)]


def normalize_cols(cols):
    m = {}
    for c in cols:
        k = str(c).strip().lower()
        k = re.sub(r"[()]", "", k)
        k = re.sub(r"\s+", "_", k)
        m[k] = str(c)
    return m


def boris_to_frames(df, beh, fps, n):
    cm = normalize_cols(list(df.columns))
    bcol = cm.get("behavior") or cm.get("behaviour")
    tcol = cm.get("behavior_type") or cm.get("behaviour_type")
    timecol = cm.get("time")
    sub = df[df[bcol].astype(str).str.lower() == beh.lower()]
    if sub.empty:
        return np.zeros(n, dtype=bool)
    t = pd.to_numeric(sub[timecol], errors="coerce").to_numpy()
    typ = sub[tcol].astype(str).str.upper().to_numpy()
    o = np.argsort(t); t, typ = t[o], typ[o]
    y = np.zeros(n, dtype=bool); s_t = None
    for ti, wi in zip(t, typ):
        if not np.isfinite(ti): continue
        if wi == "START":
            s_t = float(ti)
        elif wi == "STOP" and s_t is not None:
            ss = max(0, int(math.floor(s_t * fps)))
            ee = min(n, int(math.ceil(float(ti) * fps)))
            if ee > ss: y[ss:ee] = True
            s_t = None
    return y


# -------------------------- File matching --------------------------
def parse_subj(p):
    m = re.match(r"^(K\d{4})_", p.name, re.IGNORECASE)
    return m.group(1).upper() if m else None


def find_dlc(boris_p):
    s = parse_subj(boris_p)
    if s is None: return None
    sd = DATACAMUS_DIR / s
    if not sd.exists(): return None
    stem = boris_p.name.replace(".avi.csv", "")
    cands = list(sd.glob(stem + "*DLC*.csv"))
    if not cands:
        cands = [p for p in sd.glob(stem + "*.csv") if "dlc" in p.name.lower()]
    cands.sort(key=lambda p: len(p.name), reverse=True)
    return cands[0] if cands else None


# -------------------------- Rule definitions --------------------------
# Five Feed rules, all with static hopper anchor
FEED_RULES = [
    dict(name="F1_matlab_h65_dx10",  head=65, dx=10,   dwell=0.0),
    dict(name="F2_geom_h65",         head=65, dx=None, dwell=0.0),
    dict(name="F3_dwell_h75_0p3s",   head=75, dx=None, dwell=0.3),
    dict(name="F4_dwell_h75_0p5s",   head=75, dx=None, dwell=0.5),
    dict(name="F5_dwell_h65_0p3s",   head=65, dx=None, dwell=0.3),
]

# Five Drink rules, all with static spout anchor
DRINK_RULES = [
    dict(name="D1_matlab_h20_n10",      head=20, nose=10),
    dict(name="D2_best_h30_n18",        head=30, nose=18),
    dict(name="D3_h40_n25",             head=40, nose=25),
    dict(name="D4_tight_h25_n15",       head=25, nose=15),
    dict(name="D5_verytight_h20_n12",   head=20, nose=12),
]


def feed_pred(dlc, fps, hopper_xy, cfg):
    hx, hy = hopper_xy
    head_x, head_y = dlc_get_xy(
        dlc, ["Nosetip", "EyeR", "EyeL", "EaroutsideR", "EaroutsideL", "Neck"], P_THRESH)
    nose_x, _ = dlc_get_xy(dlc, ["Nosetip"], P_THRESH)
    d = np.sqrt((head_x - hx) ** 2 + (head_y - hy) ** 2)
    pred = d < cfg["head"]
    if cfg["dx"] is not None:
        pred = pred & ((nose_x - hx) < cfg["dx"])
    return postproc(pred, fps, dwell_s=cfg["dwell"])


def drink_pred(dlc, fps, spout_xy, cfg):
    sx, sy = spout_xy
    head_x, head_y = dlc_get_xy(
        dlc, ["Nosetip", "EyeR", "EyeL", "EaroutsideR", "EaroutsideL", "Neck"], P_THRESH)
    nose_x, nose_y = dlc_get_xy(dlc, ["Nosetip"], P_THRESH)
    dh = np.sqrt((head_x - sx) ** 2 + (head_y - sy) ** 2)
    dn = np.sqrt((nose_x - sx) ** 2 + (nose_y - sy) ** 2)
    pred = (dh < cfg["head"]) & (dn < cfg["nose"])
    return postproc(pred, fps, dwell_s=0.0)


# -------------------------- Plot helpers --------------------------
TN_COLOR = np.array([0.95, 0.95, 0.95])  # near-white background
TP_COLOR = np.array([0.00, 0.00, 0.00])  # black
FP_COLOR = np.array([0.86, 0.18, 0.18])  # red
FN_COLOR = np.array([0.18, 0.40, 0.86])  # blue


def color_strip(gt: np.ndarray, pred: np.ndarray) -> np.ndarray:
    n = len(gt)
    rgb = np.tile(TN_COLOR, (n, 1))
    tp = gt & pred
    fp = (~gt) & pred
    fn = gt & (~pred)
    rgb[tp] = TP_COLOR
    rgb[fp] = FP_COLOR
    rgb[fn] = FN_COLOR
    return rgb


def gt_only_strip(gt: np.ndarray) -> np.ndarray:
    n = len(gt)
    rgb = np.tile(TN_COLOR, (n, 1))
    rgb[gt] = TP_COLOR
    return rgb


def plot_video(vid, fps, n_frames, gt_feed, gt_drink, feed_preds, drink_preds, out_path):
    n_feed_rows = 1 + len(feed_preds)
    n_drink_rows = 1 + len(drink_preds)

    fig, axes = plt.subplots(
        2, 1, figsize=(13, 5.5),
        gridspec_kw={"height_ratios": [n_feed_rows, n_drink_rows]},
    )

    for ax, gt, preds, title in [
        (axes[0], gt_feed,  feed_preds,  "Feed"),
        (axes[1], gt_drink, drink_preds, "Drink"),
    ]:
        n_rows = 1 + len(preds)
        img = np.tile(TN_COLOR, (n_rows, n_frames, 1))
        img[0] = gt_only_strip(gt)
        for i, (name, pred) in enumerate(preds):
            img[i + 1] = color_strip(gt, pred)

        ax.imshow(img, aspect="auto", interpolation="nearest")
        ax.set_yticks(range(n_rows))
        ax.set_yticklabels(["BORIS GT"] + [n for n, _ in preds], fontsize=9)
        # imshow puts row 0 at the top by default; that's where we want BORIS GT

        # X ticks every minute
        total_min = (n_frames / fps) / 60.0
        major = max(1, int(round(total_min / 12)))
        n_ticks_min = int(np.floor(total_min)) + 1
        ticks = np.arange(0, n_ticks_min, major) * 60 * fps
        ax.set_xticks(ticks)
        ax.set_xticklabels([f"{int(t / fps / 60)}m" for t in ticks], fontsize=8)
        ax.set_xlim(0, n_frames - 1)

        ax.set_title(f"{title}: BORIS GT vs DLC rules (static anchor) — {vid}",
                     fontsize=10, loc="left")
        for sp in ["top", "right"]:
            ax.spines[sp].set_visible(False)

    handles = [
        Patch(facecolor=TP_COLOR, label="TP (BORIS=1, DLC=1)"),
        Patch(facecolor=FP_COLOR, label="FP (BORIS=0, DLC=1)"),
        Patch(facecolor=FN_COLOR, label="FN (BORIS=1, DLC=0)"),
        Patch(facecolor=TN_COLOR, edgecolor="0.6", label="TN (both 0)"),
    ]
    fig.legend(handles=handles, ncol=4, loc="lower center",
               bbox_to_anchor=(0.5, -0.02), fontsize=9, frameon=False)
    fig.tight_layout(rect=[0, 0.03, 1, 1])
    fig.savefig(out_path, dpi=DPI, bbox_inches="tight")
    plt.close(fig)


# -------------------------- Main --------------------------
def main():
    boris_files = sorted(BORIS_DIR.glob("*.avi.csv"))
    if not boris_files:
        raise FileNotFoundError(f"No BORIS files in {BORIS_DIR}")

    n_done = 0
    for bp in boris_files:
        try:
            dp = find_dlc(bp)
            if dp is None:
                print(f"[SKIP] {bp.name}: no matching DLC csv")
                continue

            df_b = read_boris(bp)
            df_d = read_dlc(dp)

            # FPS from BORIS if available
            fps = FPS_DEFAULT
            cm = normalize_cols(list(df_b.columns))
            if "fps" in cm:
                v = pd.to_numeric(df_b[cm["fps"]], errors="coerce")
                if np.isfinite(v).any():
                    fps = float(np.nanmedian(v))

            n = len(df_d)
            if n <= 0:
                print(f"[SKIP] {bp.name}: empty DLC")
                continue

            gt_feed = boris_to_frames(df_b, "Feed",  fps, n)
            gt_drink = boris_to_frames(df_b, "Drink", fps, n)

            hopper = static_anchor(df_d, ["FoodHopperN", "FoodHopperS"], P_THRESH, n)
            spout = static_anchor(df_d, ["WaterSpoutTip"], P_THRESH, n)

            feed_preds = [(c["name"], feed_pred(df_d, fps, hopper, c)) for c in FEED_RULES]
            drink_preds = [(c["name"], drink_pred(df_d, fps, spout, c)) for c in DRINK_RULES]

            vid = bp.name.replace(".csv", "")
            out = OUT_DIR / f"ethogram_{vid}.png"
            plot_video(vid, fps, n, gt_feed, gt_drink, feed_preds, drink_preds, out)
            print(f"[OK] {vid}")
            n_done += 1

        except Exception as e:
            print(f"[ERR] {bp.name}: {e}")

    print(f"\nWrote {n_done} ethogram PNGs to: {OUT_DIR}")


if __name__ == "__main__":
    main()