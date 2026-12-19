"""Exports golden fixtures for the Dart plan engine (EIS-10).

Runs the reference scripts in this folder and writes their computed
results as JSON to test/fixtures/golden/. The Dart golden tests compare
the engine against these files day by day, so CI does not need Python.

    python tool/reference/plan_generator/export_golden.py

Only reads the reference; it never changes it. mk.py writes its .tex file
at import, so the import runs inside a temporary directory.

Regenerate deliberately: when a plan rule changes on purpose (for example
after EIS-39 cites new sources), update the reference first, run this
script and commit the new fixtures together with the Dart change.
"""
import datetime as dt
import importlib
import json
import os
import re
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
OUT = REPO / "test" / "fixtures" / "golden"

sys.path.insert(0, str(HERE))

KIND = {"Hauptlauf": "main", "Leichter Lauf": "easy"}
DAYHEAD = re.compile(r"\\dayhead\{[^}]*\}\{(\d{2})\.(\d{2})\.\}")
SESS = re.compile(r"\\sess\{cRun\}\{LAUFEN\}\{[^}]*\}\{([^}]*)\}\{(\d+) min\}")
DOSE = re.compile(r"(\d+) x (\d+)")


def _import_mk():
    cwd = os.getcwd()
    with tempfile.TemporaryDirectory() as tmp:
        os.chdir(tmp)
        try:
            return importlib.import_module("mk")
        finally:
            os.chdir(cwd)


def _rendered_days(mk):
    """Per rendered day: (day, month) -> (kind label, minutes, follow-up)."""
    days = {}
    current = None
    for chunk in mk.out:
        head = DAYHEAD.search(chunk)
        if head:
            current = (int(head[1]), int(head[2]))
            days[current] = {"label": None, "minutes": None, "followUp": None}
        sess = SESS.search(chunk)
        if sess and current:
            days[current]["label"] = sess[1]
            days[current]["minutes"] = int(sess[2])
        if current and chunk.startswith(r"\begin{stp}"):
            if "Laufkräftigung" in chunk:
                days[current]["followUp"] = "runnerStrength"
            elif "dehnen" in chunk:
                days[current]["followUp"] = "stretching"
    return days


def run_walk_fixture():
    mk = _import_mk()
    rendered = _rendered_days(mk)
    days = []
    for date, session in mk.plan:
        r = rendered[(date.day, date.month)]
        entry = {"date": date.isoformat(), "isoWeekday": date.isoweekday()}
        if session is None:
            entry["type"] = "rest"
        else:
            label, (repeats, run_s, walk_s) = session
            assert r["label"] == label, (date, r, label)
            entry.update(
                type=KIND[label],
                repeats=repeats,
                runSeconds=run_s,
                walkSeconds=walk_s,
                totalMinutes=r["minutes"],
                followUp=r["followUp"],
            )
        days.append(entry)
    return {
        "source": "tool/reference/plan_generator/mk.py",
        "note": "Run/walk restart plan. Days from mk.plan; totalMinutes and "
        "followUp read from the rendered LaTeX (mk.out).",
        "generator": "tool/reference/plan_generator/export_golden.py",
        "start": mk.plan[0][0].isoformat(),
        "end": mk.plan[-1][0].isoformat(),
        "days": days,
    }


def morning_routine_fixture():
    import gen
    import sessions

    weeks = []
    for w in gen.WEEK_ORDER:
        routine = sessions.morgenroutine(w)
        doses = []
        # Steps 0 and 1 (cat-cow, world's greatest stretch) are fixed.
        for step in routine["steps"][2:]:
            m = DOSE.search(step)
            assert m, step
            doses.append({"sets": int(m[1]), "amount": int(m[2])})
        weeks.append(
            {
                "week": w,
                "monday": gen.monday(w).isoformat(),
                "level": sessions.mr_level(w),
                "deload": w in sessions.DELOAD,
                "minutes": routine["minutes"],
                "doses": doses,
            }
        )
    return {
        "source": "tool/reference/plan_generator/sessions.py and gen.py",
        "note": "Morning routine per plan week: level (mr_level), deload "
        "(DELOAD), week Mondays (gen.monday, W1_MON). doses are the "
        "'sets x amount' of each level-specific step of morgenroutine(w), "
        "in order; amount is reps or seconds.",
        "generator": "tool/reference/plan_generator/export_golden.py",
        "week1Monday": gen.W1_MON.isoformat(),
        "weeks": weeks,
    }


def _write(name, data):
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / name
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print(f"wrote {path.relative_to(REPO)}")


if __name__ == "__main__":
    _write("run_walk_mk.json", run_walk_fixture())
    _write("morning_routine_sessions.json", morning_routine_fixture())
