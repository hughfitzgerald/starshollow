#!/usr/bin/env python3
# /// script
# requires-python = ">=3.11"
# dependencies = [
#   "matplotlib",
# ]
# ///
"""
Report for a captive return test bed run (scripts/captive-testbed.js).

    uv run testbed/captive_report.py <results folder> [--pack <pack folder>]

Writes into the results folder:
  analysis.tsv     one line per run: results.tsv plus where the ball left the ramp
  outcomes.png     outcome counts per scenario
  top_view.png     every subway trajectory from above (hairpin and left leg), by outcome
  profile.png      height above the DrainSubway floor along the ramp, by outcome
  lateral.png      distance from the ramp's centerline along the ramp, by outcome
  sweep_*.png      home rate against the swept value, for sweep scenarios
  sweep_summary.tsv  per sweep: the home rate at each value, and the lowest value
                   from which every value up is home in every run
  game_drain.tsv   game_drain runs: which ball (in drain order) went to the subway,
                   by drain gap
and prints a short summary.

The ramp geometry comes from the pack's parts/DrainSubway.json (default: the source
pack). The centerline is a Catmull-Rom spline through the drag points, with corners
at points that aren't smooth; the floor runs from height_bottom at the first point
(the s_CaptiveRampKicker end) to height_top at the last (the drain end).
"""

import argparse
import csv
import json
import math
import sys
from collections import Counter, defaultdict
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]

OUTCOME_COLORS = {
    "home": "#2a9d8f",
    "fell": "#e63946",
    "escaped_up": "#f4a261",
    "switch": "#9b5de5",
    "stalled": "#8d99ae",
    "timeout": "#495057",
    "home_left": "#ffb703",
    "out_of_bounds": "#d62828",
    "setup_failed": "#adb5bd",
    "not_sent": "#6a4c93",
    "two_sent": "#ff006e",
    "early_done": "#8338ec",
    "dt2_down": "#fb5607",
    "loop": "#bc6c25",
}


def outcome_key(o):
    return o.split(":", 1)[0] if o.startswith(("switch:", "loop:")) else o


def color(o):
    return OUTCOME_COLORS.get(outcome_key(o), "#000000")


# --- ramp geometry ---
def centerline(ramp, per_segment=24):
    pts = [(p["center"]["x"], p["center"]["y"], p.get("smooth", True)) for p in ramp["dragpoints"]]
    out = []
    n = len(pts)
    for i in range(n - 1):
        p1, p2 = pts[i], pts[i + 1]
        p0 = pts[i - 1] if (i > 0 and p1[2]) else p1
        p3 = pts[i + 2] if (i + 2 < n and p2[2]) else p2
        for k in range(per_segment):
            t = k / per_segment
            t2, t3 = t * t, t * t * t
            x = 0.5 * ((2 * p1[0]) + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            out.append((x, y))
    out.append(pts[-1][:2])
    s = [0.0]
    for a, b in zip(out, out[1:]):
        s.append(s[-1] + math.dist(a, b))
    return out, s


class Ramp:
    def __init__(self, ramp_json):
        self.pts, self.s = centerline(ramp_json)
        self.length = self.s[-1]
        self.h0 = ramp_json["height_bottom"]
        self.h1 = ramp_json["height_top"]
        self.half_width = ramp_json.get("width_bottom", 65) / 2

    def edge(self, side):
        """x and y lists of one side of the ramp (its floor's edge)"""
        xs, ys = [], []
        for i, (x, y) in enumerate(self.pts):
            a = self.pts[max(i - 1, 0)]
            b = self.pts[min(i + 1, len(self.pts) - 1)]
            dx, dy = b[0] - a[0], b[1] - a[1]
            L = math.hypot(dx, dy) or 1e-9
            xs.append(x - side * dy / L * self.half_width)
            ys.append(y + side * dx / L * self.half_width)
        return xs, ys

    def nearest(self, x, y):
        """(distance along the ramp from the kicker end, lateral distance, floor height there)"""
        best = (1e30, 0.0)
        for i, (a, b) in enumerate(zip(self.pts, self.pts[1:])):
            dx, dy = b[0] - a[0], b[1] - a[1]
            L2 = dx * dx + dy * dy or 1e-9
            t = max(0.0, min(1.0, ((x - a[0]) * dx + (y - a[1]) * dy) / L2))
            px, py = a[0] + t * dx, a[1] + t * dy
            d = math.hypot(x - px, y - py)
            if d < best[0]:
                best = (d, self.s[i] + t * math.sqrt(L2))
        d, s = best
        return s, d, self.h0 + (self.h1 - self.h0) * s / self.length


# --- data ---
def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def read_tsv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f, delimiter="\t"))


def subway_samples(run, traj):
    """Samples from the subway kick until the captive ramp kicker (or the end)."""
    t_eject = num(run["t_subway_eject"])
    t_ramp = num(run["t_ramp_kicker"])
    out = []
    for r in traj:
        t = num(r["t"])
        if t is None or t_eject is None or t < t_eject:
            continue
        if t_ramp is not None and t > t_ramp:
            break
        out.append({k: (num(v) if k not in ("phase", "state") else v) for k, v in r.items()})
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("results")
    ap.add_argument("--pack", default=str(ROOT / (ROOT / "gamename.txt").read_text().split()[0]))
    a = ap.parse_args()
    res = Path(a.results)
    runs = read_tsv(res / "results.tsv")
    if not runs:
        sys.exit(f"no runs in {res / 'results.tsv'}")
    ramp = Ramp(json.loads((Path(a.pack) / "parts" / "DrainSubway.json").read_text()))

    # --- per-run analysis ---
    analysed = []
    trajs = {}
    for run in runs:
        tf = res / run["traj"]
        traj = read_tsv(tf) if tf.exists() else []
        samples = subway_samples(run, traj)
        info = {"s_left_ramp": "", "max_lateral": "", "max_lateral_s": "", "max_above_floor": "", "max_above_floor_s": "", "max_above_floor_t": ""}
        prof = []
        for p in samples:
            if p["x"] is None:
                continue
            s, lat, floor = ramp.nearest(p["x"], p["y"])
            above = p["z"] - floor
            prof.append((p["t"], s, lat, above, p["x"], p["y"], p["z"]))
        if prof:
            ml = max(prof, key=lambda q: q[2])
            ma = max(prof, key=lambda q: q[3])
            info.update(max_lateral=round(ml[2], 1), max_lateral_s=round(ml[1]), max_above_floor=round(ma[3], 1),
                        max_above_floor_s=round(ma[1]), max_above_floor_t=round(ma[0]))
            left = next((q for q in prof if q[2] > ramp.half_width), None)
            if left:
                info["s_left_ramp"] = round(left[1])
        analysed.append({**run, **info})
        trajs[(run["scenario"], run["run"])] = prof

    cols = list(runs[0].keys()) + ["s_left_ramp", "max_lateral", "max_lateral_s", "max_above_floor", "max_above_floor_s", "max_above_floor_t"]
    with open(res / "analysis.tsv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=cols, delimiter="\t", extrasaction="ignore")
        w.writeheader()
        w.writerows(analysed)

    # --- summary ---
    by_scn = defaultdict(Counter)
    for r in runs:
        by_scn[r["scenario"]][outcome_key(r["outcome"])] += 1
    print(f"ramp centerline length {ramp.length:.0f}, half width {ramp.half_width:.1f}")
    for scn, c in by_scn.items():
        total = sum(c.values())
        print(f"{scn:30s} home {c['home']:3d}/{total:<3d}  " + ", ".join(f"{k} {v}" for k, v in c.most_common() if k != "home"))
    fails = [r for r in analysed if r["outcome"] != "home"]
    if fails:
        print("\nnot home:")
        for r in fails:
            print(f"  {r['scenario']} #{r['run']}: {r['outcome']} {r['detail']}  left ramp at s={r['s_left_ramp'] or '-'}"
                  f"  max above floor {r['max_above_floor'] or '-'} at s={r['max_above_floor_s'] or '-'} t={r['max_above_floor_t'] or '-'}")
    session = res / "session.txt"
    if session.exists():
        parts = [l.split("\t", 1)[-1] for l in session.read_text().splitlines() if "parts:" in l or "build:" in l]
        if parts:
            print("\n" + "\n".join(parts))

    # --- plots ---
    scns = list(by_scn)
    kinds = sorted({k for c in by_scn.values() for k in c}, key=lambda k: (k != "home", k))
    fig, ax = plt.subplots(figsize=(max(6, 0.6 * len(scns) + 3), 4.5))
    bottom = [0] * len(scns)
    for k in kinds:
        vals = [by_scn[s][k] for s in scns]
        ax.bar(scns, vals, bottom=bottom, color=OUTCOME_COLORS.get(k, "#000"), label=k)
        bottom = [b + v for b, v in zip(bottom, vals)]
    ax.set_ylabel("runs")
    ax.set_title("Captive return outcomes")
    ax.legend(frameon=False, fontsize=8)
    plt.xticks(rotation=45, ha="right", fontsize=8)
    fig.tight_layout()
    fig.savefig(res / "outcomes.png", dpi=150)
    plt.close(fig)

    cx = [p[0] for p in ramp.pts]
    cy = [p[1] for p in ramp.pts]

    fig, ax = plt.subplots(figsize=(6, 8))
    for side in (-1, 1):
        ex, ey = ramp.edge(side)
        ax.plot(ex, ey, color="#adb5bd", lw=0.8, zorder=0)
    ax.plot(cx, cy, color="#6c757d", lw=0.8, ls="--", zorder=1)
    for r in analysed:
        prof = trajs[(r["scenario"], r["run"])]
        if prof:
            ax.plot([q[4] for q in prof], [q[5] for q in prof], color=color(r["outcome"]), lw=0.7, alpha=0.6)
    ax.set_xlim(640, 960)
    ax.set_ylim(520, 20)
    ax.set_aspect("equal")
    ax.set_title("Subway trajectories, hairpin and left leg (top view)")
    handles = [plt.Line2D([], [], color=OUTCOME_COLORS.get(k, "#000"), label=k) for k in kinds]
    ax.legend(handles=handles, frameon=False, fontsize=8, loc="lower left")
    fig.tight_layout()
    fig.savefig(res / "top_view.png", dpi=150)
    plt.close(fig)

    for name, idx, ylabel, ref in (("profile", 3, "ball center above ramp floor", 25), ("lateral", 2, "distance from ramp centerline", ramp.half_width)):
        fig, ax = plt.subplots(figsize=(10, 4))
        for r in analysed:
            prof = trajs[(r["scenario"], r["run"])]
            if prof:
                ax.plot([q[1] for q in prof], [q[idx] for q in prof], color=color(r["outcome"]), lw=0.7, alpha=0.6)
        ax.axhline(ref, color="#6c757d", ls="--", lw=0.8)
        ax.set_xlabel("distance along DrainSubway from the s_CaptiveRampKicker end")
        ax.set_ylabel(ylabel)
        ax.invert_xaxis()  # the ball travels from the drain end (high s) to the kicker end (s = 0)
        ax.legend(handles=handles, frameon=False, fontsize=8)
        fig.tight_layout()
        fig.savefig(res / f"{name}.png", dpi=150)
        plt.close(fig)

    # sweeps: scenarios that share a base name and differ in one value
    sweep_cols = {"subway_kick_force": "subway kick force", "subway_kick_angle": "subway kick angle",
                  "ramp_kick_force": "ramp kick force", "ramp_kick_angle": "ramp kick angle",
                  "upper_kick_force": "upper kick force", "upper_kick_angle": "upper kick angle",
                  "drain_kick_force": "drain kick force", "drain_kick_angle": "drain kick angle",
                  "drain_gap_ms": "drain gap (ms)", "kick_force_jitter": "kick force jitter",
                  "ball_mass": "ball mass"}
    summary_rows = []
    for col, label in sweep_cols.items():
        groups = defaultdict(lambda: defaultdict(Counter))
        for r in runs:
            v = num(r.get(col))
            if v is None:
                continue
            base = r.get("base") or r["scenario"].rsplit("_", 1)[0]
            groups[base][v][r["outcome"] == "home"] += 1
        for base, vals in groups.items():
            if len(vals) < 2:
                continue
            xs = sorted(vals)
            ns = [vals[x][True] + vals[x][False] for x in xs]
            ys = [100 * vals[x][True] / n for x, n in zip(xs, ns)]
            # the lowest value from which every value up is home every time
            lowest = None
            for x, y in zip(reversed(xs), reversed(ys)):
                if y < 100:
                    break
                lowest = x
            for x, y, n in zip(xs, ys, ns):
                summary_rows.append({"sweep": base, "column": col, "value": x, "runs": n, "home_pct": round(y),
                                     "lowest_always_home": "" if lowest is None else lowest})
            if col.endswith("_force"):
                print(f"{base}: {label} always home from {format(lowest, 'g') if lowest is not None else '(never)'} up"
                      f"  ({', '.join(f'{x:g}:{y:.0f}%' for x, y in zip(xs, ys))})")
            fig, ax = plt.subplots(figsize=(6, 3.5))
            ax.plot(xs, ys, marker="o", color=OUTCOME_COLORS["home"])
            for x, y, n in zip(xs, ys, ns):
                ax.annotate(f"n={n}", (x, y), textcoords="offset points", xytext=(0, 6), ha="center", fontsize=7)
            if lowest is not None:
                ax.axvline(lowest, color="#888", linestyle="--", linewidth=1)
            ax.set_ylim(-5, 105)
            ax.set_xlabel(label)
            ax.set_ylabel("% home")
            ax.set_title(base)
            fig.tight_layout()
            fig.savefig(res / f"sweep_{base}_{col}.png", dpi=150)
            plt.close(fig)
    if summary_rows:
        with open(res / "sweep_summary.tsv", "w", newline="") as f:
            w = csv.DictWriter(f, fieldnames=list(summary_rows[0]), delimiter="\t")
            w.writeheader()
            w.writerows(summary_rows)

    # game_drain: which ball went home, and what became of the run, by drain gap
    game = [r for r in runs if r.get("start") == "game_drain"]
    if game:
        rows = defaultdict(lambda: {"runs": 0, "outcomes": Counter(), "sent": Counter(), "ball_started": []})
        for r in game:
            k = (r.get("base") or r["scenario"], r.get("balls"), r.get("drains"), num(r.get("drain_gap_ms")))
            g = rows[k]
            g["runs"] += 1
            g["outcomes"][outcome_key(r["outcome"])] += 1
            g["sent"][r.get("sent_ball") or "-"] += 1
            if num(r.get("t_ball_started")) is not None:
                g["ball_started"].append(num(r["t_ball_started"]))
        with open(res / "game_drain.tsv", "w", newline="") as f:
            w = csv.writer(f, delimiter="\t")
            w.writerow(["scenario", "balls", "drains", "drain_gap_ms", "runs", "outcomes", "sent_ball (drain order)", "t_next_ball_started_ms"])
            print("\ngame_drain (sent ball = which drained ball went to the subway, in drain order):")
            for (base, balls, drains, gap), g in sorted(rows.items(), key=lambda kv: (kv[0][0], kv[0][3] or 0)):
                oc = ", ".join(f"{k} {v}" for k, v in g["outcomes"].most_common())
                sent = ", ".join(f"#{k}: {v}" for k, v in sorted(g["sent"].items()))
                bs = ", ".join(f"{t:g}" for t in g["ball_started"])
                w.writerow([base, balls, drains, gap, g["runs"], oc, sent, bs])
                print(f"  {base} gap {gap:g} ms: {oc}; sent {sent}")

    print(f"\nwrote analysis.tsv and plots to {res}")


if __name__ == "__main__":
    main()
