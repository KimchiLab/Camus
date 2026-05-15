#!/usr/bin/env python3
"""
compare_boris_vs_dlc_feature_sweep_FIXED_ANCHOR.py
==================================================

Tests the hypothesis that replacing per-frame anchor coordinates
(FoodHopper, WaterSpoutTip) with ONE static anchor per video --
computed from high-confidence detections only -- recovers
behavior frames currently lost when the mouse occludes the landmark.

Design (paired):
  Each candidate rule is run TWICE per video, once with dynamic anchors
  (current behavior, identical to the previous sweep) and once with
  static anchors (new). The ONLY thing that differs between paired
  conditions is the anchor mode, so any F1/TP/FN differences attribute
  cleanly to the anchor logic.

Output files (all in OUT_DIR):
  - per_video_metrics.csv                 (one row per video x rule)
  - type_summary.csv                      (mean +/- SEM across videos)
  - type_confusion_counts_aggregate.csv   (TP/FP/FN/TN summed across videos)
  - anchor_diagnostics.csv                (one row per video x anchor)
  - paired_delta_summary.csv              (static minus dynamic, per rule)
  - figure_F1_vs_type.{pdf,png}           (paired bars dynamic vs static)
  - figure_confusions_Feed_by_type.{pdf,png}
  - figure_confusions_Drink_by_type.{pdf,png}

Run:
  python compare_boris_vs_dlc_feature_sweep_FIXED_ANCHOR.py
"""
from __future__ import annotations

import math
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

# ============================== USER CONFIG ==============================
import platform

# Auto-detect platform and pick the right base path
if platform.system() == "Windows":
    _BASE = Path(r"\\fsmresfiles\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus")
else:  # macOS / Linux
    _BASE = Path("/Volumes/fsmresfiles/Neurology/Kimchi_Lab/AnimalProjects/Camus")

BORIS_DIR = _BASE / "ManualAnnotation" / "BORIS Manual Annotation Files"
DATACAMUS_DIR = _BASE / "DataCamus"

OUT_DIR = BORIS_DIR / "BORIS_vs_DLC_Comparisons_FEATURE_SWEEP_FIXED_ANCHOR"
OUT_DIR.mkdir(parents=True, exist_ok=True)

FPS_DEFAULT = 30.0
P_THRESH = 0.90  # same as MATLAB

# Temporal cleanup applied to all predictions
FILL_GAP_S = 0.15
MIN_BOUT_S = 0.25

# Static-anchor safety thresholds
ANCHOR_MIN_COVERAGE_FRAMES = 100  # need >=N high-conf frames to compute static anchor
ANCHOR_MAX_STD_PX = 8.0            # warn (in console) if std in either axis exceeds this

F1_WHEN_NO_GT_POS = 0.0
DPI = 400
# =========================================================================


# ============================== DLC HELPERS ==============================
def read_dlc_csv_multiindex(dlc_csv: Path) -> pd.DataFrame:
    """Read DLC CSV with 3 header rows (scorer/bodyparts/coords)."""
    return pd.read_csv(dlc_csv, header=[0, 1, 2])


def dlc_get_xy(df: pd.DataFrame, bodyparts: List[str], p_thresh: float
               ) -> Tuple[np.ndarray, np.ndarray]:
    """
    Per-frame median (x, y) across the listed bodyparts, taking only the
    parts whose likelihood >= p_thresh on that frame. NaN if none valid.
    Returns x_med, y_med of length n_frames.
    """
    Xs, Ys = [], []
    n = len(df)
    for bp in bodyparts:
        try:
            x = df.xs((bp, "x"),          axis=1, level=[1, 2]).to_numpy().squeeze()
            y = df.xs((bp, "y"),          axis=1, level=[1, 2]).to_numpy().squeeze()
            p = df.xs((bp, "likelihood"), axis=1, level=[1, 2]).to_numpy().squeeze()
        except Exception:
            x = np.full(n, np.nan)
            y = np.full(n, np.nan)
            p = np.full(n, -np.inf)
        mask = p >= p_thresh
        Xs.append(np.where(mask, x, np.nan))
        Ys.append(np.where(mask, y, np.nan))

    X = np.vstack(Xs).T
    Y = np.vstack(Ys).T
    with np.errstate(all="ignore"):
        return np.nanmedian(X, axis=1), np.nanmedian(Y, axis=1)


def dlc_static_anchor(df: pd.DataFrame, bodyparts: List[str], p_thresh: float,
                      n_frames: int
                      ) -> Tuple[np.ndarray, np.ndarray, Dict[str, float]]:
    """
    Compute ONE fixed (x, y) per video for a set of anchor bodyparts.
    Procedure:
      1) Build the per-frame joint reduction (same as dlc_get_xy).
      2) Take the median over all frames where the joint is finite.
      3) Broadcast that scalar to length n_frames.

    Safety:
      - If fewer than ANCHOR_MIN_COVERAGE_FRAMES frames are finite,
        we fall back to the dynamic per-frame trace (so the rest of the
        pipeline still runs and can be flagged in diagnostics).

    Returns:
        x_arr, y_arr   length-n_frames arrays (constant if static, dynamic
                       trace if fallback)
        diag           dict with n_used, coverage_frac, std_x, std_y,
                       anchor_x, anchor_y, fallback (bool)
    """
    x_per_frame, y_per_frame = dlc_get_xy(df, bodyparts, p_thresh)
    valid = np.isfinite(x_per_frame) & np.isfinite(y_per_frame)
    n_used = int(valid.sum())
    coverage_frac = n_used / max(1, n_frames)

    if n_used < ANCHOR_MIN_COVERAGE_FRAMES:
        diag = dict(
            n_used=n_used, coverage_frac=coverage_frac,
            std_x=float("nan"), std_y=float("nan"),
            anchor_x=float("nan"), anchor_y=float("nan"),
            fallback=True,
        )
        return x_per_frame, y_per_frame, diag

    anchor_x = float(np.nanmedian(x_per_frame[valid]))
    anchor_y = float(np.nanmedian(y_per_frame[valid]))
    std_x = float(np.nanstd(x_per_frame[valid], ddof=1)) if n_used > 1 else 0.0
    std_y = float(np.nanstd(y_per_frame[valid], ddof=1)) if n_used > 1 else 0.0

    diag = dict(
        n_used=n_used, coverage_frac=coverage_frac,
        std_x=std_x, std_y=std_y,
        anchor_x=anchor_x, anchor_y=anchor_y,
        fallback=False,
    )
    return (np.full(n_frames, anchor_x, dtype=float),
            np.full(n_frames, anchor_y, dtype=float),
            diag)


def _fill_short_gaps(b: np.ndarray, fill_gap_frames: int) -> np.ndarray:
    b = b.astype(bool).copy()
    n = len(b)
    if n == 0 or fill_gap_frames <= 0:
        return b
    i = 0
    while i < n:
        if not b[i]:
            j = i
            while j < n and not b[j]:
                j += 1
            gap_len = j - i
            left_one = (i - 1 >= 0 and b[i - 1])
            right_one = (j < n and b[j])
            if left_one and right_one and gap_len <= fill_gap_frames:
                b[i:j] = True
            i = j
        else:
            i += 1
    return b


def _drop_short_true_runs(b: np.ndarray, min_true_frames: int) -> np.ndarray:
    b = b.astype(bool).copy()
    n = len(b)
    if n == 0 or min_true_frames <= 1:
        return b
    i = 0
    while i < n:
        if b[i]:
            j = i
            while j < n and b[j]:
                j += 1
            if (j - i) < min_true_frames:
                b[i:j] = False
            i = j
        else:
            i += 1
    return b


def postprocess_boolean(b: np.ndarray, fps: float, fill_gap_s: float,
                        min_bout_s: float, dwell_s: float = 0.0) -> np.ndarray:
    fill_gap_frames = int(round(fill_gap_s * fps))
    min_bout_frames = int(round(min_bout_s * fps))
    dwell_frames = int(round(dwell_s * fps))
    b = _fill_short_gaps(b.astype(bool), fill_gap_frames)
    b = _drop_short_true_runs(b, max(min_bout_frames, dwell_frames))
    return b


# ============================== BORIS HELPERS ==============================
def read_boris_csv(boris_csv: Path) -> pd.DataFrame:
    df = pd.read_csv(boris_csv)
    df = df.loc[:, ~df.columns.astype(str).str.contains(r"^Unnamed", regex=True)]
    return df


def normalize_cols(cols: List[str]) -> Dict[str, str]:
    m: Dict[str, str] = {}
    for c in cols:
        k = str(c).strip().lower()
        k = re.sub(r"[()]", "", k)
        k = re.sub(r"\s+", "_", k)
        m[k] = str(c)
    return m


def boris_to_frame_labels(df_boris: pd.DataFrame, behavior_name: str,
                          fps: float, n_frames: int) -> np.ndarray:
    colmap = normalize_cols(list(df_boris.columns))
    behavior_col = colmap.get("behavior") or colmap.get("behaviour")
    btype_col = colmap.get("behavior_type") or colmap.get("behaviour_type")
    time_col = colmap.get("time")
    if behavior_col is None or btype_col is None or time_col is None:
        raise ValueError(f"BORIS missing required columns. Found: {list(df_boris.columns)}")

    sub = df_boris[df_boris[behavior_col].astype(str).str.lower() == behavior_name.lower()].copy()
    if sub.empty:
        return np.zeros(n_frames, dtype=bool)

    t = pd.to_numeric(sub[time_col], errors="coerce").to_numpy()
    typ = sub[btype_col].astype(str).str.upper().to_numpy()
    order = np.argsort(t)
    t, typ = t[order], typ[order]

    y = np.zeros(n_frames, dtype=bool)
    start_t: Optional[float] = None
    for ti, wi in zip(t, typ):
        if not np.isfinite(ti):
            continue
        if wi == "START":
            start_t = float(ti)
        elif wi == "STOP" and start_t is not None:
            s = max(0, int(math.floor(start_t * fps)))
            e = min(n_frames, int(math.ceil(float(ti) * fps)))
            if e > s:
                y[s:e] = True
            start_t = None
    return y


# ============================== METRICS ==============================
def confusion_counts(gt: np.ndarray, pred: np.ndarray) -> Tuple[int, int, int, int]:
    gt, pred = gt.astype(bool), pred.astype(bool)
    tp = int(np.sum(gt & pred))
    fp = int(np.sum(~gt & pred))
    fn = int(np.sum(gt & ~pred))
    tn = int(np.sum(~gt & ~pred))
    return tp, fp, fn, tn


def framewise_metrics_from_counts(tp, fp, fn, tn, f1_when_no_gt_pos):
    precision = tp / (tp + fp) if (tp + fp) > 0 else 0.0
    recall = tp / (tp + fn) if (tp + fn) > 0 else 0.0
    if (tp + fn) == 0:
        f1 = f1_when_no_gt_pos
    else:
        f1 = (2 * precision * recall / (precision + recall)) if (precision + recall) > 0 else 0.0
    acc = (tp + tn) / (tp + fp + fn + tn) if (tp + fp + fn + tn) > 0 else np.nan
    tnr = tn / (tn + fp) if (tn + fp) > 0 else 0.0
    bal_acc = 0.5 * (recall + tnr)
    return dict(tp=tp, fp=fp, fn=fn, tn=tn,
                precision=precision, recall=recall, f1=f1,
                accuracy=acc, balanced_accuracy=bal_acc)


def sem(x: np.ndarray) -> float:
    x = x[~np.isnan(x)]
    return 0.0 if len(x) <= 1 else float(np.std(x, ddof=1) / np.sqrt(len(x)))


# ============================== FEATURE TYPES ==============================
@dataclass(frozen=True)
class FeedType:
    name: str
    base: str               # base rule identifier (paired across anchor modes)
    dist_head_px: float
    nose_dx_lt: Optional[float] = None
    dwell_s: float = 0.0
    anchor_mode: str = "dynamic"   # "dynamic" or "static"


@dataclass(frozen=True)
class DrinkType:
    name: str
    base: str
    dist_head_px: float
    dist_nose_px: float
    anchor_mode: str = "dynamic"


# Helper to make a paired (dynamic, static) tuple for the same base rule
def _feed_pair(base: str, **kw) -> List[FeedType]:
    return [
        FeedType(name=f"{base}__dyn",    base=base, anchor_mode="dynamic", **kw),
        FeedType(name=f"{base}__static", base=base, anchor_mode="static",  **kw),
    ]

def _drink_pair(base: str, **kw) -> List[DrinkType]:
    return [
        DrinkType(name=f"{base}__dyn",    base=base, anchor_mode="dynamic", **kw),
        DrinkType(name=f"{base}__static", base=base, anchor_mode="static",  **kw),
    ]


# ====== Sweep design ======
# Each "base" rule is run with BOTH anchor modes, so we can attribute any
# F1 change purely to the anchor logic. New tighter rules (T1, T2) are
# included because they were untestable under dynamic anchors -- spout
# dropouts during licks made any tighter threshold collapse to ~0 TP.

FEED_TYPES: List[FeedType] = (
    _feed_pair("F1_matlab_h65_dx10",       dist_head_px=65, nose_dx_lt=10, dwell_s=0.0)  +
    _feed_pair("F2_geom_h65",              dist_head_px=65, nose_dx_lt=None, dwell_s=0.0) +
    _feed_pair("F3_dwell_h75_0p3s",        dist_head_px=75, nose_dx_lt=10, dwell_s=0.3) +
    _feed_pair("F4_dwell_h75_0p5s",        dist_head_px=75, nose_dx_lt=None, dwell_s=0.5) +
    _feed_pair("F5_dwell_h65_0p3s",        dist_head_px=65, nose_dx_lt=None, dwell_s=0.3)
)

DRINK_TYPES: List[DrinkType] = (
    _drink_pair("D1_matlab_h20_n10",       dist_head_px=20, dist_nose_px=10) +
    _drink_pair("D2_best_h30_n18",         dist_head_px=30, dist_nose_px=18) +
    _drink_pair("D3_h95_n65",              dist_head_px=95, dist_nose_px=65) +
    _drink_pair("D4_tight_h25_n15",        dist_head_px=25, dist_nose_px=15) +
    _drink_pair("D5_verytight_h20_n12",    dist_head_px=20, dist_nose_px=12)
)


# ============================== PER-RULE PREDICTION ==============================
def compute_feed_pred(dlc: pd.DataFrame, fps: float, p_thresh: float,
                      cfg: FeedType,
                      hopper_static: Optional[Tuple[np.ndarray, np.ndarray]] = None
                      ) -> np.ndarray:
    if cfg.anchor_mode == "static":
        if hopper_static is None:
            raise ValueError("static anchor mode requires precomputed hopper_static")
        hopper_x, hopper_y = hopper_static
    else:
        hopper_x, hopper_y = dlc_get_xy(dlc, ["FoodHopperN", "FoodHopperS"], p_thresh)

    head_parts = ["Nosetip", "EyeR", "EyeL", "EaroutsideR", "EaroutsideL", "Neck"]
    head_x, head_y = dlc_get_xy(dlc, head_parts, p_thresh)
    nose_x, _ = dlc_get_xy(dlc, ["Nosetip"], p_thresh)

    dist_head = np.sqrt((head_x - hopper_x) ** 2 + (head_y - hopper_y) ** 2)
    pred = dist_head < cfg.dist_head_px
    if cfg.nose_dx_lt is not None:
        pred = pred & ((nose_x - hopper_x) < cfg.nose_dx_lt)

    pred = postprocess_boolean(pred, fps, FILL_GAP_S, MIN_BOUT_S, dwell_s=cfg.dwell_s)
    return pred


def compute_drink_pred(dlc: pd.DataFrame, fps: float, p_thresh: float,
                       cfg: DrinkType,
                       spout_static: Optional[Tuple[np.ndarray, np.ndarray]] = None
                       ) -> np.ndarray:
    if cfg.anchor_mode == "static":
        if spout_static is None:
            raise ValueError("static anchor mode requires precomputed spout_static")
        spout_x, spout_y = spout_static
    else:
        spout_x, spout_y = dlc_get_xy(dlc, ["WaterSpoutTip"], p_thresh)

    head_parts = ["Nosetip", "EyeR", "EyeL", "EaroutsideR", "EaroutsideL", "Neck"]
    head_x, head_y = dlc_get_xy(dlc, head_parts, p_thresh)
    nose_x, nose_y = dlc_get_xy(dlc, ["Nosetip"], p_thresh)

    dist_head = np.sqrt((head_x - spout_x) ** 2 + (head_y - spout_y) ** 2)
    dist_nose = np.sqrt((nose_x - spout_x) ** 2 + (nose_y - spout_y) ** 2)
    pred = (dist_head < cfg.dist_head_px) & (dist_nose < cfg.dist_nose_px)
    pred = postprocess_boolean(pred, fps, FILL_GAP_S, MIN_BOUT_S, dwell_s=0.0)
    return pred


# ============================== FILE MATCHING ==============================
def parse_subject_from_boris_name(boris_csv: Path) -> str:
    m = re.match(r"^(K\d{4})_", boris_csv.name, re.IGNORECASE)
    if not m:
        raise ValueError(f"Cannot parse subject from BORIS filename: {boris_csv.name}")
    return m.group(1).upper()


def dlc_path_from_boris(boris_csv: Path) -> Path:
    subj = parse_subject_from_boris_name(boris_csv)
    subj_dir = DATACAMUS_DIR / subj
    if not subj_dir.exists():
        raise FileNotFoundError(f"Subject folder not found: {subj_dir}")
    video_stem = boris_csv.name.replace(".avi.csv", "")
    candidates = list(subj_dir.glob(video_stem + "*DLC*.csv"))
    if not candidates:
        candidates = [p for p in subj_dir.glob(video_stem + "*.csv") if "dlc" in p.name.lower()]
    if not candidates:
        raise FileNotFoundError(f"No DLC CSV found for {boris_csv.name} under {subj_dir}")
    candidates.sort(key=lambda p: len(p.name), reverse=True)
    return candidates[0]


# ============================== PLOTTING ==============================
_DYN_COLOR = "#888888"
_STATIC_COLOR = "#1f77b4"


def plot_paired_F1(df: pd.DataFrame, out_path_noext: Path):
    """Paired bars: dynamic vs static anchor for each base rule."""
    fig = plt.figure(figsize=(11, 3.8))
    gs = fig.add_gridspec(1, 2, wspace=0.30)

    for ax_i, beh in enumerate(["Feed", "Drink"]):
        ax = fig.add_subplot(gs[0, ax_i])
        sub = df[df["behavior"] == beh].copy()
        bases = list(pd.unique(sub["base"]))

        means_dyn, sem_dyn, means_st, sem_st = [], [], [], []
        for b in bases:
            d = sub[(sub["base"] == b) & (sub["anchor_mode"] == "dynamic")]["f1"].to_numpy(dtype=float)
            s = sub[(sub["base"] == b) & (sub["anchor_mode"] == "static")]["f1"].to_numpy(dtype=float)
            means_dyn.append(float(np.nanmean(d)) if len(d) else np.nan)
            sem_dyn.append(sem(d))
            means_st.append(float(np.nanmean(s)) if len(s) else np.nan)
            sem_st.append(sem(s))

        x = np.arange(len(bases))
        width = 0.4
        ax.bar(x - width/2, means_dyn, width, yerr=sem_dyn, capsize=4,
               color=_DYN_COLOR, label="dynamic anchor")
        ax.bar(x + width/2, means_st, width, yerr=sem_st, capsize=4,
               color=_STATIC_COLOR, label="static anchor")
        ax.set_xticks(x)
        ax.set_xticklabels(bases, rotation=35, ha="right", fontsize=9)
        ax.set_ylim(0, 1.0)
        ax.set_ylabel("F1 (mean +/- SEM)")
        ax.set_title(f"{beh}: F1 by rule x anchor mode")
        ax.axhline(0.65, linewidth=1.2, linestyle="--", color="k", alpha=0.6)
        ax.text(0.02, 0.66, "target ~0.65", transform=ax.transAxes, fontsize=9, va="bottom")
        ax.grid(axis="y", alpha=0.3)
        ax.legend(loc="upper left", fontsize=9, frameon=False)
        ax.spines["top"].set_visible(False)
        ax.spines["right"].set_visible(False)

    fig.savefig(out_path_noext.with_suffix(".pdf"), bbox_inches="tight")
    fig.savefig(out_path_noext.with_suffix(".png"), dpi=DPI, bbox_inches="tight")
    plt.close(fig)


def plot_paired_confusions(counts_df: pd.DataFrame, behavior: str,
                           out_path_noext: Path):
    """
    Two-row grid: top row = dynamic anchor, bottom row = static anchor.
    Columns = base rules. One confusion matrix (TN/FP/FN/TP) per cell.
    """
    sub = counts_df[counts_df["behavior"] == behavior].copy()
    bases = list(pd.unique(sub["base"]))
    ncols = len(bases)
    nrows = 2  # dynamic, static

    fig = plt.figure(figsize=(3.2 * ncols, 3.2 * nrows + 0.5))
    gs = fig.add_gridspec(nrows, ncols, wspace=0.45, hspace=0.65)

    for ci, base in enumerate(bases):
        for ri, mode in enumerate(["dynamic", "static"]):
            ax = fig.add_subplot(gs[ri, ci])
            row = sub[(sub["base"] == base) & (sub["anchor_mode"] == mode)]
            if row.empty:
                ax.axis("off")
                continue
            row = row.iloc[0]
            tp, fp, fn, tn = int(row.tp), int(row.fp), int(row.fn), int(row.tn)

            ax.set_xlim(0, 2)
            ax.set_ylim(0, 2)
            ax.invert_yaxis()
            for x in [0, 1, 2]:
                ax.plot([x, x], [0, 2], linewidth=1)
            for y in [0, 1, 2]:
                ax.plot([0, 2], [y, y], linewidth=1)

            labels = np.array([["TN", "FP"], ["FN", "TP"]])
            vals = np.array([[tn, fp], [fn, tp]])
            for rr in range(2):
                for cc in range(2):
                    ax.text(cc + 0.5, rr + 0.42, labels[rr, cc],
                            ha="center", va="center", fontsize=11)
                    ax.text(cc + 0.5, rr + 0.72, f"{vals[rr, cc]:,}",
                            ha="center", va="center", fontsize=11)

            ax.set_xticks([0.5, 1.5])
            ax.set_xticklabels(["DLC 0", "DLC 1"], fontsize=8)
            ax.set_yticks([0.5, 1.5])
            ax.set_yticklabels(["BORIS 0", "BORIS 1"], fontsize=8)
            ttl = f"{base}\n[{mode}]"
            ax.set_title(ttl, fontsize=9)
            for sp in ax.spines.values():
                sp.set_visible(False)

    fig.suptitle(f"{behavior}: confusion counts by rule (rows = anchor mode)",
                 fontsize=12, y=1.02)
    fig.savefig(out_path_noext.with_suffix(".pdf"), bbox_inches="tight")
    fig.savefig(out_path_noext.with_suffix(".png"), dpi=DPI, bbox_inches="tight")
    plt.close(fig)


# ============================== MAIN ==============================
def main():
    boris_files = sorted(BORIS_DIR.glob("*.avi.csv"))
    if not boris_files:
        raise FileNotFoundError(f"No BORIS *.avi.csv files found in: {BORIS_DIR}")

    all_rows: List[Dict] = []
    anchor_diag_rows: List[Dict] = []
    n_ok = 0

    for boris_csv in boris_files:
        try:
            dlc_csv = dlc_path_from_boris(boris_csv)
        except Exception as e:
            print(f"[SKIP] {boris_csv.name}: cannot find DLC csv: {e}")
            continue

        try:
            df_boris = read_boris_csv(boris_csv)
            df_dlc = read_dlc_csv_multiindex(dlc_csv)

            fps = FPS_DEFAULT
            colmap = normalize_cols(list(df_boris.columns))
            fps_col = colmap.get("fps")
            if fps_col is not None:
                v = pd.to_numeric(df_boris[fps_col], errors="coerce")
                if np.isfinite(v).any():
                    fps = float(np.nanmedian(v))

            n_frames = len(df_dlc)
            if n_frames <= 0:
                raise ValueError("DLC file has 0 frames")

            subj = parse_subject_from_boris_name(boris_csv)
            vid = boris_csv.name.replace(".csv", "")

            # GT
            gt_feed = boris_to_frame_labels(df_boris, "Feed", fps, n_frames)
            gt_drink = boris_to_frame_labels(df_boris, "Drink", fps, n_frames)

            # Static anchors (computed once per video, reused across rules)
            hopper_x_s, hopper_y_s, hopper_diag = dlc_static_anchor(
                df_dlc, ["FoodHopperN", "FoodHopperS"], P_THRESH, n_frames)
            spout_x_s, spout_y_s, spout_diag = dlc_static_anchor(
                df_dlc, ["WaterSpoutTip"], P_THRESH, n_frames)
            hopper_static = (hopper_x_s, hopper_y_s)
            spout_static = (spout_x_s, spout_y_s)

            # Console flags
            for nm, d in [("hopper", hopper_diag), ("spout", spout_diag)]:
                if d["fallback"]:
                    print(f"[WARN] {vid}: {nm} static anchor FELL BACK to dynamic "
                          f"(only {d['n_used']} high-conf frames). Static rows for "
                          f"this video will mirror dynamic rows for that anchor.")
                elif (d["std_x"] > ANCHOR_MAX_STD_PX) or (d["std_y"] > ANCHOR_MAX_STD_PX):
                    print(f"[WARN] {vid}: {nm} static anchor wobbles "
                          f"(std_x={d['std_x']:.1f}, std_y={d['std_y']:.1f} px). "
                          f"Anchor may not be truly static in this session.")

            anchor_diag_rows.append({"video": vid, "subject": subj, "anchor": "hopper",
                                     **hopper_diag})
            anchor_diag_rows.append({"video": vid, "subject": subj, "anchor": "spout",
                                     **spout_diag})

            # Sweep FEED
            for ft in FEED_TYPES:
                pred = compute_feed_pred(df_dlc, fps, P_THRESH, ft,
                                         hopper_static=hopper_static)
                tp, fp, fn, tn = confusion_counts(gt_feed, pred)
                met = framewise_metrics_from_counts(tp, fp, fn, tn, F1_WHEN_NO_GT_POS)
                all_rows.append({
                    "video": vid, "subject": subj, "behavior": "Feed",
                    "type": ft.name, "base": ft.base, "anchor_mode": ft.anchor_mode,
                    **met,
                    "boris_csv": str(boris_csv), "dlc_csv": str(dlc_csv),
                })

            # Sweep DRINK
            for dt in DRINK_TYPES:
                pred = compute_drink_pred(df_dlc, fps, P_THRESH, dt,
                                          spout_static=spout_static)
                tp, fp, fn, tn = confusion_counts(gt_drink, pred)
                met = framewise_metrics_from_counts(tp, fp, fn, tn, F1_WHEN_NO_GT_POS)
                all_rows.append({
                    "video": vid, "subject": subj, "behavior": "Drink",
                    "type": dt.name, "base": dt.base, "anchor_mode": dt.anchor_mode,
                    **met,
                    "boris_csv": str(boris_csv), "dlc_csv": str(dlc_csv),
                })

            n_ok += 1
            print(f"[OK] {vid} -> {dlc_csv.name}")

        except Exception as e:
            print(f"[ERROR] {boris_csv.name}: {e}")

    if not all_rows:
        raise RuntimeError("No results produced. Check file matching / BORIS columns.")

    df = pd.DataFrame(all_rows)
    diag_df = pd.DataFrame(anchor_diag_rows)

    # ---- per-video metrics ----
    per_video_path = OUT_DIR / "per_video_metrics.csv"
    df.to_csv(per_video_path, index=False)

    # ---- summary across videos ----
    summary = (
        df.groupby(["behavior", "base", "anchor_mode", "type"])
          .agg(n_videos=("f1", lambda x: int(np.sum(~np.isnan(x)))),
               f1_mean=("f1", "mean"),
               f1_sem=("f1", lambda x: sem(x.to_numpy(dtype=float))),
               acc_mean=("accuracy", "mean"),
               balacc_mean=("balanced_accuracy", "mean"),
               prec_mean=("precision", "mean"),
               rec_mean=("recall", "mean"))
          .reset_index()
    )
    summary_path = OUT_DIR / "type_summary.csv"
    summary.to_csv(summary_path, index=False)

    # ---- aggregate confusion counts ----
    counts = (
        df.groupby(["behavior", "base", "anchor_mode", "type"])[["tp", "fp", "fn", "tn"]]
          .sum().reset_index()
    )
    counts_path = OUT_DIR / "type_confusion_counts_aggregate.csv"
    counts.to_csv(counts_path, index=False)

    # ---- anchor diagnostics ----
    diag_path = OUT_DIR / "anchor_diagnostics.csv"
    diag_df.to_csv(diag_path, index=False)

    # ---- paired delta (static minus dynamic) for each base rule ----
    pivot = summary.pivot_table(
        index=["behavior", "base"], columns="anchor_mode",
        values=["f1_mean", "rec_mean", "prec_mean"]
    )
    delta_rows = []
    for (beh, base), row in pivot.iterrows():
        try:
            delta_rows.append({
                "behavior": beh, "base": base,
                "f1_dyn": row[("f1_mean", "dynamic")],
                "f1_static": row[("f1_mean", "static")],
                "delta_f1": row[("f1_mean", "static")] - row[("f1_mean", "dynamic")],
                "recall_dyn": row[("rec_mean", "dynamic")],
                "recall_static": row[("rec_mean", "static")],
                "delta_recall": row[("rec_mean", "static")] - row[("rec_mean", "dynamic")],
                "precision_dyn": row[("prec_mean", "dynamic")],
                "precision_static": row[("prec_mean", "static")],
                "delta_precision": row[("prec_mean", "static")] - row[("prec_mean", "dynamic")],
            })
        except KeyError:
            continue
    delta_df = pd.DataFrame(delta_rows)
    delta_path = OUT_DIR / "paired_delta_summary.csv"
    delta_df.to_csv(delta_path, index=False)

    # ---- figures ----
    plot_paired_F1(df, OUT_DIR / "figure_F1_vs_type")
    plot_paired_confusions(counts, "Feed",  OUT_DIR / "figure_confusions_Feed_by_type")
    plot_paired_confusions(counts, "Drink", OUT_DIR / "figure_confusions_Drink_by_type")

    # ---- console summary ----
    print("\n=== Best types by mean F1 (per behavior) ===")
    for beh in ["Feed", "Drink"]:
        sub = summary[summary["behavior"] == beh].sort_values("f1_mean", ascending=False)
        print(f"\n{beh}:")
        print(sub[["type", "anchor_mode", "n_videos", "f1_mean", "f1_sem",
                   "rec_mean", "prec_mean"]].head(8).to_string(index=False))

    print("\n=== Paired delta (static - dynamic), sorted by delta_f1 ===")
    if not delta_df.empty:
        for beh in ["Feed", "Drink"]:
            d = delta_df[delta_df["behavior"] == beh].sort_values("delta_f1", ascending=False)
            print(f"\n{beh}:")
            print(d[["base", "f1_dyn", "f1_static", "delta_f1",
                     "delta_recall", "delta_precision"]].to_string(index=False))

    print(f"\n[DONE] Processed {n_ok} BORIS files.")
    print("Outputs:")
    print(f"  {per_video_path}")
    print(f"  {summary_path}")
    print(f"  {counts_path}")
    print(f"  {diag_path}")
    print(f"  {delta_path}")
    print(f"  Figures in: {OUT_DIR}")


if __name__ == "__main__":
    main()