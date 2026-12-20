"""Hilfsfunktionen: Escaping, Rechenmodelle (Lauf-Pace, Rad-Speed), Formatierung."""
import math
import re


def esc(s: str) -> str:
    """LaTeX-Escaping fuer Fliesstext; **fett** wird zu \\textbf{}."""
    s = s.replace("\\", "/")
    for a, b in (("%", r"\%"), ("&", r"\&"), ("#", r"\#"), ("_", r"\_"), ("$", r"\$")):
        s = s.replace(a, b)
    s = re.sub(r"\*\*(.+?)\*\*", r"\\textbf{\1}", s)
    return s


def mmss(sec: float) -> str:
    sec = int(round(sec))
    return f"{sec // 60}:{sec % 60:02d}"


def hmm(minutes: float) -> str:
    m = int(round(minutes))
    return f"{m // 60}:{m % 60:02d}"


# ---------------- Laufen: Daniels/Gilbert-Formeln ----------------

def _vo2(v):  # v in m/min
    return -4.60 + 0.182258 * v + 0.000104 * v * v


def _pct(t):  # t in min
    return 0.8 + 0.1894393 * math.exp(-0.012778 * t) + 0.2989558 * math.exp(-0.1932605 * t)


def vdot_from(dist_m, t_min):
    return _vo2(dist_m / t_min) / _pct(t_min)


def v_for_vo2(vo2):
    a, b, c = 0.000104, 0.182258, -(4.60 + vo2)
    return (-b + math.sqrt(b * b - 4 * a * c)) / (2 * a)


def pace_for_frac(vdot, frac):
    """Sekunden pro km bei Anteil frac von VDOT."""
    v = v_for_vo2(vdot * frac)
    return 1000 / v * 60


def race_time(vdot, dist_m):
    lo, hi = 5.0, 600.0
    for _ in range(80):
        mid = (lo + hi) / 2
        if vdot_from(dist_m, mid) > vdot:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2  # min


def run_paces(t5k_sec):
    vd = vdot_from(5000, t5k_sec / 60)
    e_lo = pace_for_frac(vd, 0.70)
    e_hi = pace_for_frac(vd, 0.62)
    t = pace_for_frac(vd, 0.88)
    i = pace_for_frac(vd, 0.975)
    hm = race_time(vd, 21097.5) * 60
    r_pace = hm / 21.0975 * 1.05  # Koppel-/Renn-Pace: ca. 5 % langsamer als offener HM
    tri_hm = r_pace * 21.0975
    return dict(vdot=vd, e=(e_lo, e_hi), r=r_pace, t=t, i=i, hm=hm, tri_hm=tri_hm)


# ---------------- Rad: Leistung -> Geschwindigkeit ----------------

def speed_kmh(power, cda=0.32, mass=85.0, crr=0.005, rho=1.2, eff=0.97):
    p = power * eff
    lo, hi = 0.1, 25.0
    for _ in range(80):
        v = (lo + hi) / 2
        need = 0.5 * rho * cda * v ** 3 + crr * mass * 9.81 * v
        if need > p:
            hi = v
        else:
            lo = v
    return (lo + hi) / 2 * 3.6
