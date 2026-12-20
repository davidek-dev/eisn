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


# Reference step heads (text before the colon) -> Dart Exercise and
# ExerciseVariant names. Exact matches only: an unknown head fails loudly,
# so a new or renamed reference step cannot slip through unmapped.
EXERCISE_HEADS = [
    ("Katze-Kuh", "catCow"),
    ("World's Greatest Stretch", "worldsGreatestStretch"),
    ("Glute Bridge", "gluteBridge"),
    ("Unterarmstütz (Plank)", "plank"),
    ("Seitstütz", "sidePlank"),
    ("Dead Bug", "deadBug"),
    ("Wadenheben", "calfRaise"),
    ("Einbeinstand", "singleLegStand"),
    ("Copenhagen Plank", "copenhagenPlank"),
    ("Plank mit Schulter-Taps", "plankShoulderTaps"),
]
VARIANTS = {
    "": None,
    "im Vierfüßlerstand": None,
    "auf den Knien": "kneeling",
    "gestreckt": "straight",
    "gestreckt (Füße)": "straight",
    "gestreckt mit 10 Hüftsenkungen": "straightWithHipDips",
    "beidbeinig": "bothLegs",
    "einbeinig": "singleLeg",
    "einbeinig, 3 s absenken": "singleLegSlowLowering",
    "Augen offen": "eyesOpen",
    "Augen offen, auf Kissen": "eyesOpenOnCushion",
    "Augen geschlossen": "eyesClosed",
    "kurz": "shortLever",
    "kurz (Knie auf Bank)": "shortLever",
}
SETS_X = re.compile(r"(\d+) x (\d+)( s\b)?")
SINGLE = re.compile(r"^(\d+) (?:langsame )?Wdh")
HOLD = re.compile(r"(\d+) s oben halten|je (\d+) s in der Endposition")
REST = re.compile(r"(\d+) s Pause")


def _step(text):
    """One morning routine step of the reference as a dose record."""
    text = text.replace("**", "")
    head, body = text.split(": ", 1)
    for prefix, exercise in EXERCISE_HEADS:
        if head == prefix or head.startswith(prefix + " "):
            rest = head[len(prefix):].strip()
            break
    else:
        raise ValueError(f"unknown exercise: {text}")
    rest = rest.removesuffix(" an Treppenstufe")
    if rest not in VARIANTS:
        raise ValueError(f"unknown variant {rest!r}: {text}")
    m = SETS_X.search(body)
    if m:
        sets, amount, unit = int(m[1]), int(m[2]), "seconds" if m[3] else "reps"
    else:
        single = SINGLE.match(body)
        if not single:
            raise ValueError(f"no dose: {text}")
        sets, amount, unit = 1, int(single[1]), "reps"
    hold = HOLD.search(body)
    pause = REST.search(body)
    return {
        "exercise": exercise,
        "variant": VARIANTS[rest],
        "sets": sets,
        "amount": amount,
        "unit": unit,
        "perSide": "je Seite" in body or "je Bein" in body,
        "holdSeconds": int(hold[1] or hold[2]) if hold else None,
        "restSeconds": int(pause[1]) if pause else None,
    }


def morning_routine_fixture():
    import gen
    import sessions

    weeks = []
    for w in gen.WEEK_ORDER:
        routine = sessions.morgenroutine(w)
        steps = [_step(text) for text in routine["steps"]]
        level = sessions.mr_level(w)
        plank = next(s for s in steps if s["exercise"] == "plank")
        weeks.append(
            {
                "week": w,
                "monday": gen.monday(w).isoformat(),
                "level": level,
                "deload": w in sessions.DELOAD,
                # Read off the output: the plank lost a set against its
                # level table (MR_LEVELS), which only happens in reduced
                # weeks (deload or taper from week 28).
                "reduced": plank["sets"] < sessions.MR_LEVELS[level]["plank"][0],
                "minutes": routine["minutes"],
                "steps": steps,
            }
        )
    return {
        "source": "tool/reference/plan_generator/sessions.py and gen.py",
        "note": "Morning routine per plan week: level (mr_level), deload "
        "(DELOAD), reduced (read from the doses of morgenroutine(w)), week "
        "Mondays (gen.monday, W1_MON). steps are every step of "
        "morgenroutine(w) in order, mapped to Dart Exercise and "
        "ExerciseVariant names; amount is reps or seconds as unit says, "
        "holdSeconds is the hold per rep when unit is reps.",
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
