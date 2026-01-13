#!/usr/bin/env python3
from __future__ import annotations

import math
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt

# ========================= USER CONFIG =========================
BORIS_DIR = Path(r"\\fsmresfiles\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\ManualAnnotation\BORIS Manual Annotation Files")
DATACAMUS_DIR = Path(r"\\fsmresfiles\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus")

OUT_DIR = BORIS_DIR / "BORIS_vs_DLC_Comparisons_FEATURE_SWEEP"
OUT_DIR.mkdir(parents=True, exist_ok=True)

FPS_DEFAULT = 30.0
P_THRESH = 0.90  # DLC likelihood threshold used in your MATLAB scripts

# Cleanup / debouncing (applied to all feature outputs)
FILL_GAP_S = 0.15   # fill small gaps inside bouts
MIN_BOUT_S = 0.25   # drop extremely short bouts (global minimum)

# If a video has no GT positives, set F1 to 0 (not NaN) for reporting
F1_WHEN_NO_GT_POS = 0.0

DPI = 400
# ===============================================================


# ========================= DLC HELPERS =========================
def read_dlc_csv_multiindex(dlc_csv: Path) -> pd.DataFrame:
    """
    Reads DLC CSV with 3 header rows (scorer/bodyparts/coords).
    Returns a DataFrame with MultiIndex columns.
    """
    return pd.read_csv(dlc_csv, header=[0, 1, 2])


def dlc_get_xy(df: pd.DataFrame, bodyparts: List[str], p_thresh: float) -> Tuple[np.ndarray, np.ndarray]:
    """
    MATLAB-like behavior:
      For each frame, take all requested bodyparts with likelihood>=p_thresh
      and return nanmedian across those valid points (x and y separately).
    """
    Xs, Ys = [], []
    n = len(df)

    for bp in bodyparts:
        try:
            x = df.xs((bp, "x"), axis=1, level=[1, 2]).to_numpy().squeeze()
            y = df.xs((bp, "y"), axis=1, level=[1, 2]).to_numpy().squeeze()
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
        x_med = np.nanmedian(X, axis=1)
        y_med = np.nanmedian(Y, axis=1)

    return x_med, y_med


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
            run_len = j - i
            if run_len < min_true_frames:
                b[i:j] = False
            i = j
        else:
            i += 1
    return b


def postprocess_boolean(
    b: np.ndarray,
    fps: float,
    fill_gap_s: float,
    min_bout_s: float,
    dwell_s: float = 0.0,
) -> np.ndarray:
    """
    SOP post-processing:
      1) Fill tiny 0-gaps inside bouts (anti-flicker)
      2) Drop extremely short bouts (global minimum)
      3) Optional dwell requirement: keep only bouts lasting >= dwell_s
         (dwell_s can be > min_bout_s for stricter persistence)
    """
    b = b.astype(bool).copy()
    fill_gap_frames = int(round(fill_gap_s * fps))
    min_bout_frames = int(round(min_bout_s * fps))
    dwell_frames = int(round(dwell_s * fps))

    b = _fill_short_gaps(b, fill_gap_frames)

    # enforce the stricter of min_bout and dwell (if dwell used)
    min_true_frames = max(min_bout_frames, dwell_frames)
    b = _drop_short_true_runs(b, min_true_frames)
    return b


# ========================= BORIS HELPERS =========================
def read_boris_csv(boris_csv: Path) -> pd.DataFrame:
    df = pd.read_csv(boris_csv)
    df = df.loc[:, ~df.columns.astype(str).str.contains(r"^Unnamed", regex=True)]
    return df


def normalize_cols(cols: List[str]) -> Dict[str, str]:
    """
    Normalization:
      - lower
      - strip
      - spaces -> underscore
      - remove parentheses
    """
    m: Dict[str, str] = {}
    for c in cols:
        k = str(c).strip().lower()
        k = re.sub(r"[()]", "", k)
        k = re.sub(r"\s+", "_", k)
        m[k] = str(c)
    return m


def boris_to_frame_labels(df_boris: pd.DataFrame, behavior_name: str, fps: float, n_frames: int) -> np.ndarray:
    """
    Converts BORIS START/STOP rows into a per-frame boolean vector for one behavior.
    Works across BORIS header variants by normalized column lookup.
    """
    colmap = normalize_cols(list(df_boris.columns))

    behavior_col = colmap.get("behavior") or colmap.get("behaviour")
    btype_col = colmap.get("behavior_type") or colmap.get("behaviour_type")
    time_col = colmap.get("time")

    if behavior_col is None or btype_col is None or time_col is None:
        raise ValueError(
            f"BORIS missing required columns (need Behavior, Behavior type, Time). Found: {list(df_boris.columns)}"
        )

    sub = df_boris[df_boris[behavior_col].astype(str).str.lower() == behavior_name.lower()].copy()
    if sub.empty:
        return np.zeros(n_frames, dtype=bool)

    t = pd.to_numeric(sub[time_col], errors="coerce").to_numpy()
    typ = sub[btype_col].astype(str).str.upper().to_numpy()

    order = np.argsort(t)
    t = t[order]
    typ = typ[order]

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


# ========================= METRICS =========================
def confusion_counts(gt: np.ndarray, pred: np.ndarray) -> Tuple[int, int, int, int]:
    gt = gt.astype(bool)
    pred = pred.astype(bool)
    tp = int(np.sum(gt & pred))
    fp = int(np.sum(~gt & pred))
    fn = int(np.sum(gt & ~pred))
    tn = int(np.sum(~gt & ~pred))
    return tp, fp, fn, tn


def framewise_metrics_from_counts(tp: int, fp: int, fn: int, tn: int, f1_when_no_gt_pos: float) -> Dict[str, float]:
    precision = tp / (tp + fp) if (tp + fp) > 0 else 0.0
    recall = tp / (tp + fn) if (tp + fn) > 0 else 0.0

    # If no GT positives, define F1 as 0 for consistent reporting
    if (tp + fn) == 0:
        f1 = f1_when_no_gt_pos
    else:
        f1 = (2 * precision * recall / (precision + recall)) if (precision + recall) > 0 else 0.0

    acc = (tp + tn) / (tp + fp + fn + tn) if (tp + fp + fn + tn) > 0 else np.nan
    tnr = tn / (tn + fp) if (tn + fp) > 0 else 0.0
    bal_acc = 0.5 * (recall + tnr)

    return dict(
        tp=tp, fp=fp, fn=fn, tn=tn,
        precision=precision, recall=recall, f1=f1,
        accuracy=acc, balanced_accuracy=bal_acc,
    )


def sem(x: np.ndarray) -> float:
    x = x[~np.isnan(x)]
    if len(x) <= 1:
        return 0.0
    return float(np.std(x, ddof=1) / np.sqrt(len(x)))


# ========================= FEATURE TYPES =========================
@dataclass(frozen=True)
class FeedType:
    """
    Feeding rule options:
      - dist_head_px: threshold on head-to-hopper distance (pixels)
      - nose_dx_lt: optional constraint on (Nosetip_x - Hopper_x) < threshold
      - dwell_s: optional persistence requirement (seconds)
    """
    name: str
    dist_head_px: float
    nose_dx_lt: Optional[float] = None
    dwell_s: float = 0.0  # 0 disables dwell beyond MIN_BOUT_S


@dataclass(frozen=True)
class DrinkType:
    """
    Drinking rule options (geometry only here; no dwell):
      - dist_head_px: threshold on head-to-spout distance (pixels)
      - dist_nose_px: threshold on nose-to-spout distance (pixels)
    """
    name: str
    dist_head_px: float
    dist_nose_px: float


def compute_feed_pred(dlc: pd.DataFrame, fps: float, p_thresh: float, cfg: FeedType) -> np.ndarray:
    # Hopper location
    hopper_x, hopper_y = dlc_get_xy(dlc, ["FoodHopperN", "FoodHopperS"], p_thresh)

    # Head definition (MATLAB-style)
    head_parts = ["Nosetip", "EyeR", "EyeL", "EaroutsideR", "EaroutsideL", "Neck"]
    head_x, head_y = dlc_get_xy(dlc, head_parts, p_thresh)

    # Nose for dx constraint (MATLAB-style)
    nose_x, nose_y = dlc_get_xy(dlc, ["Nosetip"], p_thresh)

    dist_head = np.sqrt((head_x - hopper_x) ** 2 + (head_y - hopper_y) ** 2)
    pred = dist_head < cfg.dist_head_px

    if cfg.nose_dx_lt is not None:
        dx = nose_x - hopper_x
        pred = pred & (dx < cfg.nose_dx_lt)

    pred = postprocess_boolean(pred, fps, FILL_GAP_S, MIN_BOUT_S, dwell_s=cfg.dwell_s)
    return pred


def compute_drink_pred(dlc: pd.DataFrame, fps: float, p_thresh: float, cfg: DrinkType) -> np.ndarray:
    spout_x, spout_y = dlc_get_xy(dlc, ["WaterSpoutTip"], p_thresh)

    head_parts = ["Nosetip", "EyeR", "EyeL", "EaroutsideR", "EaroutsideL", "Neck"]
    head_x, head_y = dlc_get_xy(dlc, head_parts, p_thresh)
    nose_x, nose_y = dlc_get_xy(dlc, ["Nosetip"], p_thresh)

    dist_head = np.sqrt((head_x - spout_x) ** 2 + (head_y - spout_y) ** 2)
    dist_nose = np.sqrt((nose_x - spout_x) ** 2 + (nose_y - spout_y) ** 2)

    pred = (dist_head < cfg.dist_head_px) & (dist_nose < cfg.dist_nose_px)

    pred = postprocess_boolean(pred, fps, FILL_GAP_S, MIN_BOUT_S, dwell_s=0.0)
    return pred


# ========================= TYPE DEFINITIONS =========================
# FEEDING: 
FEED_TYPES: List[FeedType] = [
    # #1 = MATLAB (65 px head distance + dx < 10)
    FeedType("FeedType1_matlab_head65_dx10", dist_head_px=65, nose_dx_lt=10, dwell_s=0.0),

    # #2-4 = geometry constraints only (no dwell), just exploring thresholds
    FeedType("FeedType2_geom_head70_dx10", dist_head_px=70, nose_dx_lt=10, dwell_s=0.0),
    FeedType("FeedType3_geom_head60_dx10", dist_head_px=60, nose_dx_lt=10, dwell_s=0.0),
    FeedType("FeedType4_geom_head65_dx8",  dist_head_px=65, nose_dx_lt=8,  dwell_s=0.0),

    # #5-6 = best feeding versions using dwell time (improves FN -> TP)
    FeedType("FeedType5_dwell_head75_only_0p3s", dist_head_px=75, nose_dx_lt=None, dwell_s=0.3),
    FeedType("FeedType6_dwell_head75_only_0p5s", dist_head_px=75, nose_dx_lt=None, dwell_s=0.5),
]

# DRINKING: 
DRINK_TYPES: List[DrinkType] = [
    # #1 = MATLAB (head<20 AND nose<10)
    DrinkType("DrinkType1_matlab_head20_nose10", dist_head_px=20, dist_nose_px=10),

    # #2 = best so far 
    DrinkType("DrinkType2_best_head30_nose18", dist_head_px=30, dist_nose_px=18),

    # #3-6 = loosen around #2 to migrate FN -> TP (expect some FP increase)
    DrinkType("DrinkType3_head35_nose18", dist_head_px=35, dist_nose_px=18),
    DrinkType("DrinkType4_head30_nose22", dist_head_px=30, dist_nose_px=22),
    DrinkType("DrinkType5_head35_nose22", dist_head_px=35, dist_nose_px=22),
    DrinkType("DrinkType6_head40_nose25", dist_head_px=40, dist_nose_px=25),
]


# ========================= FILE MATCHING =========================
def parse_subject_from_boris_name(boris_csv: Path) -> str:
    m = re.match(r"^(K\d{4})_", boris_csv.name, re.IGNORECASE)
    if not m:
        raise ValueError(f"Cannot parse subject from BORIS filename: {boris_csv.name}")
    return m.group(1).upper()


def dlc_path_from_boris(boris_csv: Path) -> Path:
    """
    BORIS example:
      K0028_20240503-111748_Cam25.avi.csv
    DLC is found in:
      DATACAMUS_DIR/K0028/   and starts with: K0028_20240503-111748_Cam25
    """
    subj = parse_subject_from_boris_name(boris_csv)
    subj_dir = DATACAMUS_DIR / subj
    if not subj_dir.exists():
        raise FileNotFoundError(f"Subject folder not found: {subj_dir}")

    video_stem = boris_csv.name.replace(".avi.csv", "")  # e.g., K0028_..._Cam25
    candidates = list(subj_dir.glob(video_stem + "*DLC*.csv"))
    if not candidates:
        # fallback: any csv containing 'dlc' with same prefix
        candidates = [p for p in subj_dir.glob(video_stem + "*.csv") if "dlc" in p.name.lower()]

    if not candidates:
        raise FileNotFoundError(f"No DLC CSV found for {boris_csv.name} under {subj_dir}")

    candidates.sort(key=lambda p: len(p.name), reverse=True)
    return candidates[0]


# ========================= PLOTTING =========================
def plot_f1_vs_type(df: pd.DataFrame, out_path_noext: Path):
    fig = plt.figure(figsize=(10, 3.6))
    gs = fig.add_gridspec(1, 2, wspace=0.30)
    ax1 = fig.add_subplot(gs[0, 0])
    ax2 = fig.add_subplot(gs[0, 1])

    for ax, beh in [(ax1, "Feed"), (ax2, "Drink")]:
        sub = df[df["behavior"] == beh].copy()
        types = list(sub["type"].unique())

        means, errors = [], []
        for t in types:
            vals = sub[sub["type"] == t]["f1"].to_numpy(dtype=float)
            means.append(float(np.nanmean(vals)))
            errors.append(sem(vals))

        x = np.arange(len(types))
        ax.bar(x, means, yerr=errors, capsize=5)
        ax.set_xticks(x)
        ax.set_xticklabels(types, rotation=45, ha="right", fontsize=9)
        ax.set_ylim(0, 1.0)
        ax.set_ylabel("F1")
        ax.set_title(f"{beh} F1 vs Feature Type")
        ax.axhline(0.65, linewidth=1.5, linestyle="--")
        ax.text(0.02, 0.66, "target ~0.65", transform=ax.transAxes, fontsize=9, va="bottom")
        ax.grid(axis="y", alpha=0.3)
        ax.spines["top"].set_visible(False)
        ax.spines["right"].set_visible(False)

    fig.savefig(out_path_noext.with_suffix(".pdf"), bbox_inches="tight")
    fig.savefig(out_path_noext.with_suffix(".png"), dpi=DPI, bbox_inches="tight")
    plt.close(fig)


def plot_confusion_per_type(counts_df: pd.DataFrame, behavior: str, out_path_noext: Path):
    """
    Multi-panel confusion matrices across types for one behavior:
      rows = BORIS (GT), cols = DLC Pred
      [[TN, FP],
       [FN, TP]]
    """
    sub = counts_df[counts_df["behavior"] == behavior].copy()
    types = list(sub["type"].unique())
    n = len(types)

    ncols = 3
    nrows = int(math.ceil(n / ncols))

    fig = plt.figure(figsize=(3.6 * ncols, 3.2 * nrows))
    gs = fig.add_gridspec(nrows, ncols, wspace=0.45, hspace=0.60)

    for i, t in enumerate(types):
        r = i // ncols
        c = i % ncols
        ax = fig.add_subplot(gs[r, c])

        row = sub[sub["type"] == t].iloc[0]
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
                ax.text(cc + 0.5, rr + 0.48, labels[rr, cc], ha="center", va="center", fontsize=12)
                ax.text(cc + 0.5, rr + 0.78, f"{vals[rr, cc]:,}", ha="center", va="center", fontsize=11)

        ax.set_xticks([0.5, 1.5])
        ax.set_xticklabels(["DLC Pred 0", "DLC Pred 1"], fontsize=9)
        ax.set_yticks([0.5, 1.5])
        ax.set_yticklabels(["BORIS 0", "BORIS 1"], fontsize=9)
        ax.set_title(t, fontsize=10)

        for sp in ax.spines.values():
            sp.set_visible(False)

    # hide empty panels
    for j in range(n, nrows * ncols):
        ax = fig.add_subplot(gs[j // ncols, j % ncols])
        ax.axis("off")

    fig.savefig(out_path_noext.with_suffix(".pdf"), bbox_inches="tight")
    fig.savefig(out_path_noext.with_suffix(".png"), dpi=DPI, bbox_inches="tight")
    plt.close(fig)


# ========================= MAIN =========================
def main():
    boris_files = sorted(BORIS_DIR.glob("*.avi.csv"))
    if not boris_files:
        raise FileNotFoundError(f"No BORIS *.avi.csv files found in: {BORIS_DIR}")

    all_rows = []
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

            # FPS from BORIS if present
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

            # BORIS GT per-frame
            gt_feed = boris_to_frame_labels(df_boris, "Feed", fps, n_frames)
            gt_drink = boris_to_frame_labels(df_boris, "Drink", fps, n_frames)

            subj = parse_subject_from_boris_name(boris_csv)
            vid = boris_csv.name.replace(".csv", "")

            # Sweep FEED
            for ft in FEED_TYPES:
                pred = compute_feed_pred(df_dlc, fps, P_THRESH, ft)
                tp, fp, fn, tn = confusion_counts(gt_feed, pred)
                met = framewise_metrics_from_counts(tp, fp, fn, tn, F1_WHEN_NO_GT_POS)
                all_rows.append({
                    "video": vid,
                    "subject": subj,
                    "behavior": "Feed",
                    "type": ft.name,
                    **met,
                    "boris_csv": str(boris_csv),
                    "dlc_csv": str(dlc_csv),
                })

            # Sweep DRINK
            for dt in DRINK_TYPES:
                pred = compute_drink_pred(df_dlc, fps, P_THRESH, dt)
                tp, fp, fn, tn = confusion_counts(gt_drink, pred)
                met = framewise_metrics_from_counts(tp, fp, fn, tn, F1_WHEN_NO_GT_POS)
                all_rows.append({
                    "video": vid,
                    "subject": subj,
                    "behavior": "Drink",
                    "type": dt.name,
                    **met,
                    "boris_csv": str(boris_csv),
                    "dlc_csv": str(dlc_csv),
                })

            n_ok += 1
            print(f"[OK] {vid} -> {dlc_csv.name}")

        except Exception as e:
            print(f"[ERROR] {boris_csv.name}: {e}")

    if not all_rows:
        raise RuntimeError("No results produced. Check file matching / BORIS columns / DLC files.")

    df = pd.DataFrame(all_rows)

    # Save per-video metrics
    per_video_path = OUT_DIR / "per_video_metrics.csv"
    df.to_csv(per_video_path, index=False)

    # Summary (mean ± SEM across videos)
    summary = (
        df.groupby(["behavior", "type"])
          .agg(
              n_videos=("f1", lambda x: int(np.sum(~np.isnan(x)))),
              f1_mean=("f1", "mean"),
              f1_sem=("f1", lambda x: sem(x.to_numpy(dtype=float))),
              acc_mean=("accuracy", "mean"),
              balacc_mean=("balanced_accuracy", "mean"),
              prec_mean=("precision", "mean"),
              rec_mean=("recall", "mean"),
          )
          .reset_index()
    )
    summary_path = OUT_DIR / "type_summary.csv"
    summary.to_csv(summary_path, index=False)

    # Aggregate confusion across videos
    counts = (
        df.groupby(["behavior", "type"])[["tp", "fp", "fn", "tn"]]
          .sum()
          .reset_index()
    )
    counts_path = OUT_DIR / "type_confusion_counts_aggregate.csv"
    counts.to_csv(counts_path, index=False)

    # Figures
    plot_f1_vs_type(df, OUT_DIR / "figure_F1_vs_type")
    plot_confusion_per_type(counts, "Feed", OUT_DIR / "figure_confusions_Feed_by_type")
    plot_confusion_per_type(counts, "Drink", OUT_DIR / "figure_confusions_Drink_by_type")

    # Print best types
    print("\n=== Best types by mean F1 ===")
    for beh in ["Feed", "Drink"]:
        sub = summary[summary["behavior"] == beh].sort_values("f1_mean", ascending=False)
        print(f"\n{beh}:")
        print(sub[["type", "n_videos", "f1_mean", "f1_sem", "acc_mean", "balacc_mean", "rec_mean", "prec_mean"]]
              .head(6).to_string(index=False))

    print(f"\n[DONE] Processed {n_ok} BORIS files successfully.")
    print(f"[DONE] Wrote:\n  {per_video_path}\n  {summary_path}\n  {counts_path}\n  Figures in: {OUT_DIR}")


if __name__ == "__main__":
    main()
