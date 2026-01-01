#!/usr/bin/env python3
from __future__ import annotations

import json
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd

# ============================== CONFIG ==============================
BORIS_DIR = Path(r"\\fsmresfiles\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\ManualAnnotation\BORIS Manual Annotation Files")
DLC_ROOT  = Path(r"\\fsmresfiles\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\DataCamus")
OUT_ROOT  = BORIS_DIR / "BORIS_vs_DLC_Comparisons"  # output inside BORIS folder

FPS = 30.0
P_THRESH = 0.90

# Temporal cleanup of binary detections
MIN_BOUT_S  = 0.25   # remove bouts shorter than this
MERGE_GAP_S = 0.15   # fill gaps shorter than this (merge bouts)

# Bout matching criterion
IOU_THRESHOLD = 0.10

# Behaviors to compare
KEEP_BEHAVIORS = ("Feed", "Drink")
# ===================================================================


# ============================== BORIS IO ==============================
def read_boris_csv(path: Path) -> pd.DataFrame:
    """
    Robust BORIS reader:
    - handles UTF-8 BOM
    - handles delimiter quirks
    """
    try:
        df = pd.read_csv(path, encoding="utf-8-sig")
    except Exception:
        df = pd.read_csv(path, sep=None, engine="python", encoding="utf-8-sig")
    df.columns = [str(c).strip().lstrip("\ufeff") for c in df.columns]
    return df


def canonicalize_boris_columns(df: pd.DataFrame) -> pd.DataFrame:
    """
    Canonicalize BORIS export variants:
      - 'Observation id'  -> 'Observation_id'
      - 'Image index'     -> 'Image_index'
      - 'Behavior type'   -> 'Behavior type'
      - 'Media file name' -> 'Media_file_name'
    Also tolerates underscore-style headers already present.
    """
    df = df.copy()

    # Step 1: normalize header tokens
    cleaned = []
    for c in df.columns:
        s = str(c).strip().lstrip("\ufeff")
        s = re.sub(r"\s+", "_", s)         # spaces -> underscores
        s = re.sub(r"[^\w_]", "", s)       # remove parentheses etc.
        cleaned.append(s)
    df.columns = cleaned

    # Step 2: map variants to canonical names used downstream
    rename_map = {
        # observation
        "Observation_id": "Observation_id",
        "ObservationID": "Observation_id",
        "Observation": "Observation_id",
        "Observation_name": "Observation_id",
        "Observationid": "Observation_id",

        # behavior + state
        "Behavior": "Behavior",
        "Behavior_type": "Behavior type",
        "BehaviorType": "Behavior type",
        "State": "Behavior type",
        "Event_type": "Behavior type",

        # time
        "Time": "Time",
        "Times": "Time",
        "Time_s": "Time",
        "Times_s": "Time",

        # frame index
        "Image_index": "Image_index",
        "Imageindex": "Image_index",
        "Frame": "Image_index",
        "Frame_index": "Image_index",
        "Frameindex": "Image_index",

        # media filename
        "Media_file_name": "Media_file_name",
        "Mediafilename": "Media_file_name",
        "Media": "Media_file_name",
        "Media_file": "Media_file_name",
        "Mediafile": "Media_file_name",

        # optional
        "Source": "Source",
    }

    df = df.rename(columns={k: v for k, v in rename_map.items() if k in df.columns})

    # Step 3: if still no Observation_id, infer from a plausible media/source column later;
    # we handle this in ensure_required_boris_columns().
    return df


def infer_observation_id_from_filename(boris_path: Path) -> str:
    # Kxxxx_...._CamYY.avi.csv -> Kxxxx_...._CamYY.avi
    name = boris_path.name
    if name.lower().endswith(".avi.csv"):
        return name[:-4]  # drop trailing ".csv"
    return boris_path.stem


def ensure_required_boris_columns(df: pd.DataFrame, boris_path: Path) -> pd.DataFrame:
    """
    Ensures these exist:
      - Observation_id
      - Behavior
      - Behavior type
      - Time
      - Image_index (optional; if absent we compute from Time)
    """
    df = df.copy()

    needed = ["Behavior", "Behavior type", "Time"]
    missing = [c for c in needed if c not in df.columns]
    if missing:
        raise ValueError(f"BORIS missing required columns: {missing}. Have: {list(df.columns)}")

    # Observation_id: if missing, try to derive from Media_file_name or Source; else from filename
    if "Observation_id" not in df.columns:
        if "Media_file_name" in df.columns:
            df["Observation_id"] = df["Media_file_name"].astype(str).apply(lambda s: Path(s).name)
        elif "Source" in df.columns:
            df["Observation_id"] = df["Source"].astype(str).apply(lambda s: Path(s).name if ("/" in s or "\\" in s) else s)
        else:
            df["Observation_id"] = infer_observation_id_from_filename(boris_path)

    if "Image_index" not in df.columns:
        df["Image_index"] = np.nan

    return df


def boris_to_intervals(boris_df: pd.DataFrame, fps: float, keep=KEEP_BEHAVIORS) -> pd.DataFrame:
    """
    Converts BORIS START/STOP rows to interval table with start/stop in seconds and frames.
    """
    df = boris_df.copy()
    df["Behavior"] = df["Behavior"].astype(str).str.strip()
    df = df[df["Behavior"].isin(keep)].copy()

    df["Behavior type"] = df["Behavior type"].astype(str).str.strip().str.upper()
    df = df[df["Behavior type"].isin(["START", "STOP"])].copy()

    df["Time_num"] = pd.to_numeric(df["Time"], errors="coerce")
    df = df.sort_values(["Observation_id", "Behavior", "Time_num", "Behavior type"]).reset_index(drop=True)

    open_start: Dict[Tuple[str, str], Tuple[float, int]] = {}
    rows = []

    for _, r in df.iterrows():
        obs = str(r["Observation_id"])
        beh = str(r["Behavior"])
        t = float(r["Time_num"])
        img = r["Image_index"]
        frame = int(img) if pd.notna(img) else int(round(t * fps))
        key = (obs, beh)

        if r["Behavior type"] == "START":
            open_start[key] = (t, frame)
        else:
            if key not in open_start:
                continue
            st, sf = open_start.pop(key)
            et, ef = t, frame
            if ef < sf:
                sf, ef = ef, sf
                st, et = et, st
            rows.append({
                "Observation_id": obs,
                "behavior": beh,
                "start_time_s": st,
                "stop_time_s": et,
                "start_frame": sf,
                "stop_frame": ef,
                "duration_s": et - st,
            })

    return pd.DataFrame(rows)


def intervals_to_framevec(intervals: pd.DataFrame, n_frames: int, behavior: str) -> np.ndarray:
    y = np.zeros(n_frames, dtype=bool)
    sub = intervals[intervals["behavior"] == behavior]
    for _, r in sub.iterrows():
        a = int(max(0, r["start_frame"]))
        b = int(min(n_frames - 1, r["stop_frame"]))
        if b >= a:
            y[a:b+1] = True
    return y


# ============================== DLC IO + FEATURES ==============================
def read_dlc(dlc_path: Path) -> pd.DataFrame:
    suf = dlc_path.suffix.lower()
    if suf == ".csv":
        df = pd.read_csv(dlc_path, header=[0, 1, 2], index_col=0)
    elif suf in [".h5", ".hdf", ".hdf5"]:
        df = pd.read_hdf(dlc_path)
    else:
        raise ValueError(f"Unsupported DLC format: {dlc_path}")
    try:
        df.index = df.index.astype(int)
    except Exception:
        df.index = pd.Index(range(len(df)), name="frame")
    return df


def get_xy_lh(dlc_df: pd.DataFrame, bodypart: str) -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    if not isinstance(dlc_df.columns, pd.MultiIndex) or dlc_df.columns.nlevels < 3:
        raise ValueError("DLC df must have MultiIndex columns (scorer/bodypart/coord).")
    mask = dlc_df.columns.get_level_values(1) == bodypart
    if not mask.any():
        raise KeyError(f"Bodypart '{bodypart}' not found in DLC columns.")
    sub = dlc_df.loc[:, mask]

    def pull(coord: str) -> np.ndarray:
        cm = sub.columns.get_level_values(2) == coord
        col = sub.loc[:, cm].columns[0]  # first scorer
        return sub[col].to_numpy(dtype=float)

    return pull("x"), pull("y"), pull("likelihood")


def dlc_joint_point(dlc_df: pd.DataFrame, bodyparts: List[str], p_thresh: float) -> Tuple[np.ndarray, np.ndarray]:
    """
    Median x/y across the provided bodyparts for frames where likelihood>=p_thresh.
    If none valid in a frame -> NaN.
    """
    xs, ys, valids = [], [], []
    for bp in bodyparts:
        x, y, lh = get_xy_lh(dlc_df, bp)
        xs.append(x); ys.append(y); valids.append(lh >= p_thresh)
    X = np.where(np.vstack(valids), np.vstack(xs), np.nan)
    Y = np.where(np.vstack(valids), np.vstack(ys), np.nan)
    return np.nanmedian(X, axis=0), np.nanmedian(Y, axis=0)


def compute_feed_drink_bools(dlc_df: pd.DataFrame, p_thresh: float) -> Tuple[np.ndarray, np.ndarray, Dict[str, np.ndarray]]:
    # Hopper
    FoodHopper_x, FoodHopper_y = dlc_joint_point(dlc_df, ["FoodHopperN", "FoodHopperS"], p_thresh)

    # MouseHead = median(Nosetip, EyeR, EyeL, EaroutsideR, EaroutsideL, Neck)
    MouseHead_x, MouseHead_y = dlc_joint_point(
        dlc_df,
        ["Nosetip", "EyeR", "EyeL", "EaroutsideR", "EaroutsideL", "Neck"],
        p_thresh,
    )

    # Nosetip
    Nosetip_x, Nosetip_y = dlc_joint_point(dlc_df, ["Nosetip"], p_thresh)

    # Feeding (exact MATLAB logic)
    dist_head_hopper = np.sqrt((MouseHead_x - FoodHopper_x) ** 2 + (MouseHead_y - FoodHopper_y) ** 2)
    dist_nosetip_hopper_x = Nosetip_x - FoodHopper_x  # SIGNED (exact MATLAB)
    feeding = (dist_head_hopper < 65) & (dist_nosetip_hopper_x < 10)
    feeding = np.where(np.isfinite(dist_head_hopper) & np.isfinite(dist_nosetip_hopper_x), feeding, False)

    # Water spout
    WaterSpoutTip_x, WaterSpoutTip_y = dlc_joint_point(dlc_df, ["WaterSpoutTip"], p_thresh)

    dist_head_water_spout = np.sqrt((MouseHead_x - WaterSpoutTip_x) ** 2 + (MouseHead_y - WaterSpoutTip_y) ** 2)
    dist_nosetip_water_spout = np.sqrt((Nosetip_x - WaterSpoutTip_x) ** 2 + (Nosetip_y - WaterSpoutTip_y) ** 2)

    drinking = (dist_head_water_spout < 20) & (dist_nosetip_water_spout < 10)
    drinking = np.where(np.isfinite(dist_head_water_spout) & np.isfinite(dist_nosetip_water_spout), drinking, False)

    aux = {
        "dist_head_hopper": dist_head_hopper,
        "dist_nosetip_hopper_x": dist_nosetip_hopper_x,
        "dist_head_water_spout": dist_head_water_spout,
        "dist_nosetip_water_spout": dist_nosetip_water_spout,
    }
    return feeding.astype(bool), drinking.astype(bool), aux


# ============================== POSTPROCESS + BOUTS ==============================
def smooth_binary(binary: np.ndarray, min_on: int, min_off: int) -> np.ndarray:
    x = binary.astype(np.uint8).copy()
    n = len(x)

    # remove short ON
    i = 0
    while i < n:
        if x[i] == 1:
            j = i
            while j < n and x[j] == 1:
                j += 1
            if (j - i) < min_on:
                x[i:j] = 0
            i = j
        else:
            i += 1

    # fill short OFF
    i = 0
    while i < n:
        if x[i] == 0:
            j = i
            while j < n and x[j] == 0:
                j += 1
            if (j - i) < min_off:
                x[i:j] = 1
            i = j
        else:
            i += 1

    return x.astype(bool)


@dataclass
class Bout:
    behavior: str
    start_frame: int
    stop_frame: int
    start_time_s: float
    stop_time_s: float
    duration_s: float


def binary_to_bouts(binary: np.ndarray, behavior: str, fps: float) -> List[Bout]:
    bouts: List[Bout] = []
    n = len(binary)
    i = 0
    while i < n:
        if binary[i]:
            j = i
            while j < n and binary[j]:
                j += 1
            a, b = i, j - 1
            bouts.append(Bout(behavior, a, b, a/fps, b/fps, (b-a+1)/fps))
            i = j
        else:
            i += 1
    return bouts


# ============================== METRICS ==============================
def framewise_metrics(y_true: np.ndarray, y_pred: np.ndarray) -> Dict[str, float]:
    tp = int(np.sum(y_true & y_pred))
    tn = int(np.sum((~y_true) & (~y_pred)))
    fp = int(np.sum((~y_true) & y_pred))
    fn = int(np.sum(y_true & (~y_pred)))

    def safe(a, b): return float(a / b) if b else 0.0

    precision = safe(tp, tp + fp)
    recall    = safe(tp, tp + fn)
    f1        = (2 * precision * recall / (precision + recall)) if (precision + recall) else 0.0
    accuracy  = safe(tp + tn, tp + tn + fp + fn)

    # balanced accuracy = (TPR + TNR) / 2
    tpr = safe(tp, tp + fn)  # recall
    tnr = safe(tn, tn + fp)  # specificity
    balanced_accuracy = 0.5 * (tpr + tnr) if (tp+fn) and (tn+fp) else 0.0

    return {
        "tp": tp, "tn": tn, "fp": fp, "fn": fn,
        "precision": precision, "recall": recall, "f1": f1,
        "accuracy": accuracy, "balanced_accuracy": balanced_accuracy
    }


def iou(a0: int, a1: int, b0: int, b1: int) -> float:
    inter0, inter1 = max(a0, b0), min(a1, b1)
    inter = max(0, inter1 - inter0 + 1)
    union = (a1 - a0 + 1) + (b1 - b0 + 1) - inter
    return float(inter / union) if union else 0.0


def bout_level_match(gt: pd.DataFrame, pred: List[Bout], behavior: str, fps: float, iou_thr: float) -> pd.DataFrame:
    gt_b = gt[gt["behavior"] == behavior].copy()
    pred_b = [b for b in pred if b.behavior == behavior]

    used = set()
    rows = []

    for _, g in gt_b.iterrows():
        ga, gb = int(g["start_frame"]), int(g["stop_frame"])

        best_i, best_j = 0.0, None
        for j, p in enumerate(pred_b):
            if j in used:
                continue
            v = iou(ga, gb, p.start_frame, p.stop_frame)
            if v > best_i:
                best_i, best_j = v, j

        if best_j is not None and best_i >= iou_thr:
            used.add(best_j)
            p = pred_b[best_j]
            rows.append({
                "behavior": behavior,
                "gt_start_frame": ga, "gt_stop_frame": gb, "gt_duration_s": float(g["duration_s"]),
                "pred_start_frame": p.start_frame, "pred_stop_frame": p.stop_frame, "pred_duration_s": p.duration_s,
                "iou": best_i,
                "onset_error_s": (p.start_frame - ga) / fps,
                "offset_error_s": (p.stop_frame - gb) / fps,
                "duration_error_s": p.duration_s - float(g["duration_s"]),
            })
        else:
            rows.append({
                "behavior": behavior,
                "gt_start_frame": ga, "gt_stop_frame": gb, "gt_duration_s": float(g["duration_s"]),
                "pred_start_frame": np.nan, "pred_stop_frame": np.nan, "pred_duration_s": np.nan,
                "iou": 0.0,
                "onset_error_s": np.nan, "offset_error_s": np.nan, "duration_error_s": np.nan,
            })

    return pd.DataFrame(rows)


# ============================== DLC FILE FINDER ==============================
def subject_from_observation_id(obs_id: str) -> Optional[str]:
    m = re.match(r"^([A-Za-z]\d{4,})_", obs_id)
    return m.group(1) if m else (obs_id.split("_")[0] if "_" in obs_id else None)


def find_dlc_for_observation(obs_id: str) -> Optional[Path]:
    subj = subject_from_observation_id(obs_id)
    if subj is None:
        return None

    subj_dir = DLC_ROOT / subj
    if not subj_dir.exists():
        return None

    video_stem = Path(obs_id).stem  # drop .avi

    patterns = [
        f"{video_stem}DLC*.csv",
        f"{video_stem}*DLC*.csv",
        f"{video_stem}DLC*.h5",
        f"{video_stem}*DLC*.h5",
        f"{video_stem}DLC*.hdf5",
        f"{video_stem}*DLC*.hdf5",
    ]

    hits: List[Path] = []
    for pat in patterns:
        hits.extend(subj_dir.glob(pat))

    if not hits:
        return None

    # Prefer CSV first
    hits = sorted(hits, key=lambda p: (0 if p.suffix.lower() == ".csv" else 1, len(p.name)))
    return hits[0]


# ============================== MAIN ==============================
def main():
    OUT_ROOT.mkdir(parents=True, exist_ok=True)

    boris_files = sorted(BORIS_DIR.glob("*.avi.csv"))
    if not boris_files:
        raise FileNotFoundError(f"No '*.avi.csv' BORIS exports found in: {BORIS_DIR}")

    min_on = max(1, int(round(MIN_BOUT_S * FPS)))
    min_off = max(1, int(round(MERGE_GAP_S * FPS)))

    summary_rows = []
    missing_rows = []

    for boris_path in boris_files:
        try:
            raw = read_boris_csv(boris_path)
            raw = canonicalize_boris_columns(raw)
            boris_df = ensure_required_boris_columns(raw, boris_path)
        except Exception as e:
            print(f"[ERROR] Read/standardize BORIS failed: {boris_path.name}: {e}")
            continue

        obs_ids = [str(x) for x in boris_df["Observation_id"].dropna().unique().tolist()]
        if not obs_ids:
            obs_ids = [infer_observation_id_from_filename(boris_path)]

        for obs_id in obs_ids:
            obs_df = boris_df[boris_df["Observation_id"].astype(str) == str(obs_id)].copy()
            if obs_df.empty:
                obs_df = boris_df.copy()

            dlc_path = find_dlc_for_observation(obs_id)
            if dlc_path is None:
                missing_rows.append({"boris_file": boris_path.name, "Observation_id": obs_id})
                print(f"[WARN] DLC not found for {obs_id} (BORIS: {boris_path.name})")
                continue

            subj = subject_from_observation_id(obs_id) or "UnknownSubject"
            video_stem = Path(obs_id).stem
            out_dir = OUT_ROOT / subj / video_stem
            out_dir.mkdir(parents=True, exist_ok=True)

            try:
                dlc_df = read_dlc(dlc_path)
                n_frames = len(dlc_df)

                gt = boris_to_intervals(obs_df, fps=FPS, keep=KEEP_BEHAVIORS)

                feeding_raw, drinking_raw, aux = compute_feed_drink_bools(dlc_df, p_thresh=P_THRESH)
                feeding = smooth_binary(feeding_raw, min_on=min_on, min_off=min_off)
                drinking = smooth_binary(drinking_raw, min_on=min_on, min_off=min_off)

                pred_bouts = binary_to_bouts(feeding, "Feed", FPS) + binary_to_bouts(drinking, "Drink", FPS)

                # Save artifacts
                gt.to_csv(out_dir / "boris_groundtruth_bouts.csv", index=False)
                pd.DataFrame([b.__dict__ for b in pred_bouts]).to_csv(out_dir / "predicted_bouts.csv", index=False)

                per_frame = pd.DataFrame({
                    "frame": np.arange(n_frames, dtype=int),
                    "time_s": np.arange(n_frames, dtype=float) / FPS,
                    "pred_feed_raw": feeding_raw.astype(int),
                    "pred_feed_smoothed": feeding.astype(int),
                    "pred_drink_raw": drinking_raw.astype(int),
                    "pred_drink_smoothed": drinking.astype(int),
                    "dist_head_hopper": aux["dist_head_hopper"],
                    "dist_nosetip_hopper_x": aux["dist_nosetip_hopper_x"],
                    "dist_head_water_spout": aux["dist_head_water_spout"],
                    "dist_nosetip_water_spout": aux["dist_nosetip_water_spout"],
                })
                per_frame.to_csv(out_dir / "per_frame_signals.csv", index=False)

                # Framewise metrics
                y_gt_feed = intervals_to_framevec(gt, n_frames, "Feed")
                y_gt_drink = intervals_to_framevec(gt, n_frames, "Drink")
                m_feed = framewise_metrics(y_gt_feed, feeding)
                m_drink = framewise_metrics(y_gt_drink, drinking)

                metrics_json = {
                    "Observation_id": obs_id,
                    "boris_file": boris_path.name,
                    "dlc_file": str(dlc_path),
                    "Feed": m_feed,
                    "Drink": m_drink,
                    "params": {
                        "fps": FPS,
                        "p_thresh": P_THRESH,
                        "min_bout_s": MIN_BOUT_S,
                        "merge_gap_s": MERGE_GAP_S,
                        "iou_threshold": IOU_THRESHOLD,
                        "feeding_rule": "dist(MouseHead,FoodHopper)<65 AND (Nosetip_x-FoodHopper_x)<10 (signed)",
                        "drinking_rule": "dist(MouseHead,WaterSpoutTip)<20 AND dist(Nosetip,WaterSpoutTip)<10",
                    }
                }
                with open(out_dir / "framewise_metrics.json", "w") as f:
                    json.dump(metrics_json, f, indent=2)

                # Bout-level metrics
                bout_feed = bout_level_match(gt, pred_bouts, "Feed", FPS, IOU_THRESHOLD)
                bout_drink = bout_level_match(gt, pred_bouts, "Drink", FPS, IOU_THRESHOLD)
                pd.concat([bout_feed, bout_drink], ignore_index=True).to_csv(out_dir / "bout_level_metrics.csv", index=False)

                # Summary row
                summary_rows.append({
                    "subject": subj,
                    "Observation_id": obs_id,
                    "boris_file": boris_path.name,
                    "dlc_file": str(dlc_path),
                    "Feed_precision": m_feed["precision"], "Feed_recall": m_feed["recall"], "Feed_f1": m_feed["f1"],
                    "Drink_precision": m_drink["precision"], "Drink_recall": m_drink["recall"], "Drink_f1": m_drink["f1"],
                    "n_gt_feed_bouts": int((gt["behavior"] == "Feed").sum()),
                    "n_gt_drink_bouts": int((gt["behavior"] == "Drink").sum()),
                    "n_pred_feed_bouts": int(sum(1 for b in pred_bouts if b.behavior == "Feed")),
                    "n_pred_drink_bouts": int(sum(1 for b in pred_bouts if b.behavior == "Drink")),
                })

                print(f"[OK] {subj} / {video_stem}")

            except Exception as e:
                print(f"[ERROR] Failed {obs_id} (BORIS: {boris_path.name}): {e}")

    if summary_rows:
        pd.DataFrame(summary_rows).to_csv(OUT_ROOT / "batch_summary.csv", index=False)
        print("[OK] Wrote batch_summary.csv")

    if missing_rows:
        pd.DataFrame(missing_rows).to_csv(OUT_ROOT / "missing_dlc.csv", index=False)
        print("[WARN] Wrote missing_dlc.csv")

    print("[DONE]")


if __name__ == "__main__":
    main()
