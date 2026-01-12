#!/usr/bin/env python3
from __future__ import annotations

import json
from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib.pyplot as plt


# ----------------------- CONFIG -----------------------
OUT_ROOT = Path(r"\\fsmresfiles\fsmresfiles\Neurology\Kimchi_Lab\AnimalProjects\Camus\ManualAnnotation\BORIS Manual Annotation Files\BORIS_vs_DLC_Comparisons")
FIG_BASE = "figure_simple_TP_FP_TN_FN_labeled_feed_drink_framewise"
DPI = 600
# ------------------------------------------------------


def find_metrics_files(out_root: Path) -> list[Path]:
    return sorted(out_root.rglob("framewise_metrics.json"))


def load_one(p: Path) -> dict:
    with open(p, "r") as f:
        M = json.load(f)

    def get(b: str, k: str):
        try:
            return float(M[b][k])
        except Exception:
            return np.nan

    return {
        **{f"Feed_{k}": get("Feed", k) for k in ["tp", "fp", "fn", "tn"]},
        **{f"Drink_{k}": get("Drink", k) for k in ["tp", "fp", "fn", "tn"]},
    }


def agg_confusion(df: pd.DataFrame, behavior: str) -> tuple[int, int, int, int]:
    tp = int(np.nansum(df[f"{behavior}_tp"].to_numpy()))
    fp = int(np.nansum(df[f"{behavior}_fp"].to_numpy()))
    fn = int(np.nansum(df[f"{behavior}_fn"].to_numpy()))
    tn = int(np.nansum(df[f"{behavior}_tn"].to_numpy()))
    return tp, fp, fn, tn


def draw_labeled(ax, tp: int, fp: int, fn: int, tn: int, panel_label: str):
    # matrix is BORIS rows x DLC columns:
    # [ TN  FP ]
    # [ FN  TP ]
    mat = np.array([[tn, fp],
                    [fn, tp]], dtype=float)
    lab = np.array([["TN", "FP"],
                    ["FN", "TP"]], dtype=object)

    # draw clean grid
    ax.set_xlim(0, 2)
    ax.set_ylim(0, 2)
    ax.invert_yaxis()

    for x in [0, 1, 2]:
        ax.plot([x, x], [0, 2], linewidth=1)
    for y in [0, 1, 2]:
        ax.plot([0, 2], [y, y], linewidth=1)

    # put TN/FP/FN/TP and counts
    for r in range(2):
        for c in range(2):
            ax.text(c + 0.5, r + 0.42, lab[r, c], ha="center", va="center", fontsize=12)
            ax.text(c + 0.5, r + 0.72, f"{int(mat[r, c]):,}", ha="center", va="center", fontsize=12)

    # axis tick labels exactly as requested
    ax.set_xticks([0.5, 1.5])
    ax.set_xticklabels(["DLC Pred 0", "DLC Pred 1"], fontsize=10)
    ax.set_yticks([0.5, 1.5])
    ax.set_yticklabels(["BORIS 0", "BORIS 1"], fontsize=10)

    # minimal panel label
    ax.text(0.0, -0.22, panel_label, transform=ax.transAxes,
            ha="left", va="top", fontsize=12)

    # no spines
    for sp in ax.spines.values():
        sp.set_visible(False)


def main():
    if not OUT_ROOT.exists():
        raise FileNotFoundError(f"OUT_ROOT not found: {OUT_ROOT}")

    files = find_metrics_files(OUT_ROOT)
    if not files:
        raise FileNotFoundError(f"No framewise_metrics.json found under: {OUT_ROOT}")

    df = pd.DataFrame([load_one(p) for p in files])

    feed_tp, feed_fp, feed_fn, feed_tn = agg_confusion(df, "Feed")
    drink_tp, drink_fp, drink_fn, drink_tn = agg_confusion(df, "Drink")

    # Save counts table
    counts = pd.DataFrame([
        {"behavior": "Feed",  "TP": feed_tp,  "FP": feed_fp,  "TN": feed_tn,  "FN": feed_fn},
        {"behavior": "Drink", "TP": drink_tp, "FP": drink_fp, "TN": drink_tn, "FN": drink_fn},
    ])
    counts_path = OUT_ROOT / "framewise_TP_FP_TN_FN_aggregate.csv"
    counts.to_csv(counts_path, index=False)

    # Figure (minimal)
    fig = plt.figure(figsize=(6.8, 3.2))
    gs = fig.add_gridspec(1, 2, wspace=0.45)
    ax1 = fig.add_subplot(gs[0, 0])
    ax2 = fig.add_subplot(gs[0, 1])

    draw_labeled(ax1, feed_tp, feed_fp, feed_fn, feed_tn, "Feed")
    draw_labeled(ax2, drink_tp, drink_fp, drink_fn, drink_tn, "Drink")

    out_pdf = OUT_ROOT / f"{FIG_BASE}.pdf"
    out_png = OUT_ROOT / f"{FIG_BASE}.png"
    fig.savefig(out_pdf, bbox_inches="tight")
    fig.savefig(out_png, dpi=DPI, bbox_inches="tight")
    plt.close(fig)

    print(f"[OK] Wrote:\n  {out_pdf}\n  {out_png}\n  {counts_path}")


if __name__ == "__main__":
    main()
