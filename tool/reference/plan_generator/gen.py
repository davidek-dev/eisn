"""Erzeugt plan.tex: Projekt Sub 4:30 - Tagesgenauer Trainingsplan."""
import datetime as dt
from gen_lib import esc, mmss, hmm, run_paces, speed_kmh
from sessions import (S, DELOAD, morgenroutine, mr_short, regeneration, gym_a, gym_b, swim_s1, swim_s2,
                      bike_mi, bike_sa, bike_extra_di, runs_for_week, koppel, fmt_min, _swim, _bike)

RACE = dt.date(2027, 6, 20)
W1_MON = dt.date(2026, 11, 30)
DAYS = ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]
DAYNAME = dict(Mo="Montag", Di="Dienstag", Mi="Mittwoch", Do="Donnerstag", Fr="Freitag", Sa="Samstag", So="Sonntag")
WEEK_ORDER = [-4, -3, -2, -1] + list(range(1, 30))


def monday(w):
    if w < 0:
        return W1_MON + dt.timedelta(days=7 * w)
    return W1_MON + dt.timedelta(days=7 * (w - 1))


def wlabel(w):
    return f"V{w + 4}" if w < 0 else f"Woche {w}"


def wshort(w):
    return f"V{w + 4}" if w < 0 else f"W{w}"


def phase(w):
    if w < 0:
        return "Vorbereitung November", "Gewohnheit aufbauen, Sehnen und Gelenke an Belastung gewöhnen, Technik lernen. Alles locker."
    if w <= 4:
        return "Base 1", "Vom Gehen/Laufen zum Dauerlauf. Grundlagenausdauer auf dem Rad. Schwimm-Ausdauer statt Sprint."
    if w <= 8:
        return "Base 2", "Erster Dauerlauf, erste Koppelläufe, Kraft wird schwerer. Woche 8 = erste große Testwoche."
    if w <= 12:
        return "Base 3", "Lauf-Umfang wächst, erste Tempo-Reize, Rennrad kommt dazu. Lange Ausfahrten werden länger."
    if w <= 16:
        return "Build 1", "Schwelle und Intervalle auf Rad und Lauf, fünfter Lauftag, Renn-Watt im Training. Woche 16 = Test."
    if w <= 20:
        return "Build 2", "Höchste Intensität des Plans. Renntempo wird Routine. Neoprenanzug besorgen."
    if w <= 24:
        return "Rennspezifisch 1", "Lange Blöcke im Renntempo, große Koppeleinheiten, Freiwasser. Woche 24 = letzter Test."
    if w <= 27:
        return "Rennspezifisch 2 (Peak)", "Generalprobe, größte Wochen. Danach wird nur noch frisch gemacht."
    if w == 28:
        return "Taper", "Umfang runter, Intensität kurz halten. Du sollst am Ende der Woche hibbelig sein."
    return "Rennwoche", "Nichts Neues. Kurz, knackig, viel schlafen, viel Kohlenhydrate ab Freitag."


NOTES = {
    -4: ["Startet am Mittwoch, 04.11. Montag und Dienstag dieser Woche entfallen.",
         "Diese Woche erledigen: **Laufschuhe kaufen** (Fachgeschäft mit Laufanalyse, Neutralschuh mit guter Dämpfung, ca. 100-150 Euro), Schwimmbrille, Gym-Mitgliedschaft.",
         "Empfehlung vor dem Start: sportmedizinischer Check beim Hausarzt oder Sportarzt (Belastungs-EKG), weil du von null startest."],
    -3: ["Montag: **CSS-Test** im Schwimmbad. Ergebnis sofort in die Werte-Karte eintragen.",
         "Laufen: Es ist egal, wie langsam du läufst. Wenn du beim Laufen nicht mehr in ganzen Sätzen sprechen kannst, bist du zu schnell."],
    -2: ["Die Morgenroutine ist dein tägliches Ritual. Lieber 15 min jeden Tag als 60 min einmal."],
    -1: ["Letzte November-Woche. Ab Montag startet der Hauptplan mit Woche 1."],
    1: ["Start Hauptplan. Es ist morgens dunkel: Stirnlampe und Reflexweste für die Läufe.",
        "Gewichte im Gym notieren (Logbuch oder Handy). Ohne Notizen keine saubere Steigerung."],
    2: [],
    3: ["Weihnachtsmärkte und Feiern: Training trotzdem durchziehen, Alkohol am Vorabend von Lauf-Tagen meiden."],
    4: ["Entlastungswoche + **erster FTP-Test** (Mittwoch, Gym-Bike mit Wattanzeige).",
        "Feiertage 24.-26.12.: Schwimmbad/Gym evtl. geschlossen. Dann Einheit ersatzlos streichen oder 30 min Spaziergang."],
    5: ["**Pixel Watch** einrichten, sobald da: Laufen und Rad mit GPS/Puls aufzeichnen. Pulszonen trägst du nach dem Test in Woche 8 ein.",
        "01.01. ist Freitag = sowieso frei."],
    6: [],
    7: [],
    8: ["**Testwoche:** Montag CSS, Dienstag 5 km, Mittwoch FTP. Danach Werte-Karte komplett ausfüllen.",
        "Ab Woche 9 laufen alle Intensitäten nach Pace und Puls aus deiner Werte-Karte."],
    9: ["**Rennrad (Februar):** Kauf mit Bikefitting, Klickpedale + Schuhe, Helm, Licht, Ersatzschlauch, Minipumpe, Reifenheber. Aufsatzlenker (Clip-on) einplanen.",
        "Erste Ausfahrt: 15 min Klickpedale auf einem leeren Parkplatz üben, Anfahren und Anhalten 20 Mal.",
        "Anmeldung Vierlanden-Triathlon im Blick behalten: 2026 war er ausgebucht. Sobald die Anmeldung öffnet, sofort anmelden."],
    10: ["Einmal zu Hause **Schlauchwechsel üben** (Hinterrad), bis er unter 10 min klappt."],
    11: [],
    12: ["Entlastungswoche. Kein Test, nur weniger. Nutze die Zeit für Schlaf."],
    13: ["Ab jetzt: lange Ausfahrten draußen, sobald es trocken und über 3 Grad ist. Auf der Rolle/Gym-Bike gelten 80 % der Zeit.",
         "Neu: fünfter Lauftag (Mittwoch früh, locker). Die Morgenroutine machst du dann direkt nach dem Lauf."],
    14: [],
    15: [],
    16: ["**Testwoche:** Montag CSS, Dienstag 5 km, Mittwoch FTP. Werte-Karte aktualisieren. Checkpoint-Tabelle (Seite Sub-4:30-Check) ansehen."],
    17: ["**Neoprenanzug** bis Ende April kaufen oder für die Saison mieten. Größe im Laden anprobieren.",
         "Ostern: Karfreitag 26.03. ist Freitag = frei. Bäder an Feiertagen evtl. geschlossen."],
    18: ["Ostermontag 29.03.: Wenn das Bad zu ist, Schwimmen 1 auf Dienstagabend schieben, Kraft B entfällt dann."],
    19: [],
    20: ["Entlastungswoche. Wettkampfkleidung besorgen: Trisuit (Einteiler), Startnummernband, elastische Schnürsenkel."],
    21: ["Ab jetzt in jeder langen Ausfahrt die **Rennverpflegung** nutzen (die Gels/Getränke, die du im Rennen nimmst)."],
    22: [],
    23: ["Größte Woche des Plans. Schlaf hat jetzt Priorität vor allem anderen.",
         "Christi Himmelfahrt 06.05. (Donnerstag): Bad evtl. geschlossen, dann Schwimmen 2 auf Freitag nicht verschieben, sondern streichen."],
    24: ["**Letzte Testwoche.** Danach die Seite Rennprognose ausfüllen: Daraus kommt dein echtes Rennziel und dein Pacing.",
         "Pfingstsonntag 16.05.: Falls Gewässer/Bäder voll sind, langen Lauf früh starten."],
    25: ["**Samstag Generalprobe:** Rennausrüstung komplett (Trisuit, Rennrad im Rennsetup, Rennschuhe, Rennverpflegung).",
         "Freiwasser: erst ab ca. 16 Grad Wassertemperatur, nie allein. Hohendeicher See ist die Rennstrecke.",
         "Pfingstmontag 17.05.: Bad evtl. geschlossen. Dann Schwimmen 1 auf Dienstagabend schieben, Kraft B entfällt."],
    26: [],
    27: ["Letzte harte Woche. Ab nächster Woche wird nichts mehr aufgebaut, nur noch frisch gemacht."],
    28: ["Rad zum Service (Kette, Bremsen, Reifen). Keine neuen Reifen am Renntag, die müssen eingefahren sein.",
         "Letzte Krafteinheiten diese Woche, danach keine Kraft mehr bis zum Rennen."],
    29: ["Rennbesprechung und Startunterlagen laut Ausschreibung. Nichts Neues essen, nichts Neues anziehen."],
}


def build_week(w):
    days = {d: [] for d in DAYS}
    runs, K = runs_for_week(w)

    if w == 29:
        return race_week()

    mo_walk = 0 if w < 0 else (20 if w <= 8 else 0)
    mi_walk = 15 if w < 0 else (20 if w <= 4 else (25 if w <= 12 else 0))

    if w != -4:
        days["Mo"].append(morgenroutine(w, walk=mo_walk))
        days["Mo"].append(swim_s1(w))
        days["Di"].append(runs["Di"])
        days["Di"].append(gym_b(w))
        ex = bike_extra_di(w)
        if ex:
            days["Di"].append(ex)
    # Mittwoch
    if "Mi" in runs:
        days["Mi"].append(runs["Mi"])
        mr = morgenroutine(w)
        mr["title"] = "Morgenroutine direkt nach dem Lauf"
        days["Mi"].append(mr)
    else:
        days["Mi"].append(morgenroutine(w, walk=mi_walk))
    days["Mi"].append(bike_mi(w))
    if w not in (4, 8, 16, 24):
        days["Mi"].append(gym_a(w))
    # Donnerstag
    days["Do"].append(runs["Do"])
    days["Do"].append(swim_s2(w))
    # Samstag
    days["Sa"].append(mr_short())
    days["Sa"].append(bike_sa(w))
    if K:
        days["Sa"].append(koppel(K[0], w, K[1]))
    # Sonntag
    days["So"].append(runs["So"])
    days["So"].append(regeneration())
    if w == -4:
        days["Mo"] = None
        days["Di"] = None
    return days


def race_week():
    d = {k: [] for k in DAYS}
    d["Mo"].append(morgenroutine(28))
    d["Mo"].append(_swim("Schwimmen: Lockern + Renntempo", [
        ("Einschwimmen", [(1, 300, "locker"), (4, 50, "steigernd, 15 s Pause")]),
        ("Hauptsatz", [(4, 100, "@ Renntempo (CSS+3 s), 20 s Pause"), (4, 25, "Startsprint 15 m, dann locker, 30 s Pause")]),
        ("Ausschwimmen", [(1, 200, "locker")])]))
    d["Di"].append(S("Morgens", "run", "Lauf: Aktivierung", 30, [
        "10 min locker @ E-Pace", "**4 x 1 min @ R-Pace**, 1 min locker dazwischen", "12 min locker"]))
    d["Di"].append(S("Abends", "info", "Packliste abarbeiten (Seite Renntag)", 0, [
        "Alles auf einen Haufen legen und abhaken. Rad: Reifendruck, Kette ölen, Startnummernhalter."]))
    d["Mi"].append(mr_short())
    d["Mi"].append(_bike("Rad: Aktivierung im Rennsetup (draußen)", [
        (15, "Z2 locker"), (3, 3, "@ Renn-Watt / Rennpuls, Aeroposition", 2, "locker"), (15, "locker")]))
    d["Do"].append(S("Morgens", "run", "Lauf: Kurz + Steigerungen", 27, [
        "**20 min locker @ E-Pace**", "4 x 20 s Steigerung, 60 s gehen"]))
    d["Do"].append(S("Abends", "swim", "Schwimmen: Freiwasser-Gewöhnung (Neo)", 20, [
        "15-20 min im See mit Neo, 3 x 1 min @ Renntempo mit Sighting alle 6 Züge, Rest locker",
        "Falls kein See möglich: Halle 1000 m locker mit 4 x 50 m Renntempo"]))
    d["Fr"] = "FREI. **Kohlenhydrat-Laden Tag 1:** ca. 8 g Kohlenhydrate pro kg Körpergewicht (Nudeln, Reis, Brot, Saft), wenig Ballaststoffe und Fett. Viel trinken."
    d["Sa"].append(S("Morgens", "bike", "Rad + Lauf: Vorstart-Aktivierung", 25, [
        "15 min Rad locker mit 3 x 30 s @ Renn-Watt", "10 min Lauf locker mit 3 x 20 s Steigerung"]))
    d["Sa"].append(S("Tagsüber", "info", "Check-in + Kohlenhydrat-Laden Tag 2", 0, [
        "Rad-Check-in und Wettkampfbesprechung laut Ausschreibung. Wechselzone ablaufen: Schwimmausstieg - Rad - Radausfahrt - Radeinfahrt - Laufausgang.",
        "Kohlenhydrate ca. 8 g/kg. Letzte große Mahlzeit bis 19 Uhr. Um 22 Uhr Licht aus."]))
    d["So"] = "RACEDAY"
    return d


# ======================= LaTeX-Ausgabe =======================

KIND_COLOR = dict(routine="cRoutine", gym="cGym", swim="cSwim", bike="cBike", run="cRun", brick="cRun", info="cInfo")
KIND_LABEL = dict(routine="ROUTINE", gym="KRAFT", swim="SCHWIMMEN", bike="RAD", run="LAUFEN", brick="KOPPEL", info="INFO")


def sport_minutes(days):
    agg = dict(swim=0, bike=0, run=0, gym=0, routine=0)
    for d in DAYS:
        lst = days.get(d)
        if not isinstance(lst, list):
            continue
        for s in lst:
            k = s["kind"]
            if k == "brick":
                k = "run"
            if k in agg:
                agg[k] += s["minutes"]
    return agg


def render_session(s):
    out = []
    color = KIND_COLOR[s["kind"]]
    dur = fmt_min(s["minutes"]) if s["minutes"] else ""
    out.append(r"\sess{%s}{%s}{%s}{%s}{%s}" % (color, KIND_LABEL[s["kind"]], esc(s["slot"]), esc(s["title"]), dur))
    out.append(r"\begin{stp}")
    for st in s["steps"]:
        out.append(r"\item " + esc(st))
    out.append(r"\end{stp}")
    return "\n".join(out)


def render_week(w):
    days = build_week(w)
    mon = monday(w)
    sun = mon + dt.timedelta(days=6)
    ph, focus = phase(w)
    if w in (4, 8, 16, 24):
        focus = "Entlastung + Testwoche: weniger Umfang, dafür ehrliche Tests. Tests ausgeruht und gleichmäßig angehen."
    elif w in DELOAD:
        focus = "Entlastungswoche: weniger Umfang, gleiche Struktur. Der Körper verarbeitet jetzt die letzten drei Wochen."
    agg = sport_minutes(days)
    total = sum(agg.values()) - agg["routine"]
    tag = ""
    if w in DELOAD:
        tag = " | Entlastung" + (" + Test" if w in (4, 8, 16, 24) else "")
    lines = []
    lines.append(r"\clearpage")
    title = f"{wlabel(w)}: {mon.strftime('%d.%m.%Y')} - {sun.strftime('%d.%m.%Y')}"
    lines.append(r"\phantomsection\addcontentsline{toc}{subsection}{%s}" % esc(title + " | " + ph + tag))
    umf = (f"Training ca. {hmm(total)} h: Schwimmen {hmm(agg['swim'])} | Rad {hmm(agg['bike'])} | "
           f"Laufen {hmm(agg['run'])} | Kraft {hmm(agg['gym'])}  (+ Morgenroutine/Gehen {hmm(agg['routine'])})")
    if w == 29:
        umf = "Rennwoche - Umfang bewusst minimal"
    lines.append(r"\weekhead{%s}{%s}{%s}{%s}" % (esc(title), esc(ph + tag), esc(focus), esc(umf)))
    notes = NOTES.get(w, [])
    if notes:
        lines.append(r"\begin{notebox}\begin{stp}")
        for n in notes:
            lines.append(r"\item " + esc(n))
        lines.append(r"\end{stp}\end{notebox}")
    lines.append(r"\begin{multicols}{2}")
    for i, d in enumerate(DAYS):
        date = mon + dt.timedelta(days=i)
        lst = days[d]
        lines.append(r"\dayhead{%s}{%s}" % (DAYNAME[d], date.strftime("%d.%m.")))
        if lst is None:
            lines.append(r"\textit{Vor Planstart - entfällt.}\par")
            continue
        if d == "Fr" and (lst == [] or isinstance(lst, str)):
            txt = lst if isinstance(lst, str) else "FREI. Kein Training. Spazieren, Familie, Freunde, Schlaf."
            lines.append(r"\freebox{%s}" % esc(txt))
            continue
        if lst == "RACEDAY":
            lines.append(r"\freebox{%s}" % esc("RENNTAG: Vierlanden-Triathlon L - 2 km / 80 km / 21,1 km. Ablauf, Pacing und Verpflegung siehe Seite Renntag."))
            continue
        for s in lst:
            lines.append(render_session(s))
        lines.append(r"\logline")
    lines.append(r"\end{multicols}")
    return "\n".join(lines), total, agg


# ---------------- Nachschlagetabellen ----------------

def table_run():
    rows = []
    t = 18 * 60
    while t <= 36 * 60:
        p = run_paces(t)
        rows.append(" & ".join([
            mmss(t), f"{p['vdot']:.0f}", f"{mmss(p['e'][0])}-{mmss(p['e'][1])}", mmss(p["r"]), mmss(p["t"]),
            mmss(p["i"]), mmss(p["i"] * 0.4), mmss(p["i"] * 0.8), mmss(p["i"]), hmm(p["tri_hm"] / 60)]) + r" \\")
        t += 30
    return "\n".join(rows)


def table_css():
    rows = []
    for css in range(80, 141, 5):
        cells = [mmss(css)] + [mmss(css + d) for d in (-5, -2, 2, 3, 5, 8, 15)] + [hmm((css + 3) * 20 / 60)]
        rows.append(" & ".join(cells) + r" \\")
    return "\n".join(rows)


def table_ftp():
    rows = []
    for f in range(140, 321, 10):
        def r(a, b):
            return f"{round(f * a)}-{round(f * b)}"
        rp = f * 0.78
        v = speed_kmh(rp)
        rows.append(" & ".join([str(f), r(.56, .75), r(.76, .87), r(.88, .93), r(.95, 1.0), r(1.10, 1.15),
                                r(.75, .80), f"{v:.1f}", hmm(80 / v * 60)]) + r" \\")
    return "\n".join(rows)


def table_hr(lo, hi, bounds):
    rows = []
    for l in range(lo, hi + 1, 3):
        b = [round(l * x) for x in bounds]
        rows.append(" & ".join([str(l), f"bis {b[0] - 1}", f"{b[0]}-{b[1] - 1}", f"{b[1]}-{b[2] - 1}",
                                f"{b[2]}-{b[3] - 1}", f"ab {b[3]}"]) + r" \\")
    return "\n".join(rows)


# ---------------- Phasenübersicht ----------------

def overview_rows(weekdata):
    rows = []
    for w, total, agg in weekdata:
        mon = monday(w)
        ph, _ = phase(w)
        tag = "E" if w in DELOAD else ""
        test = {-3: "CSS", 4: "FTP", 8: "CSS/5km/FTP", 16: "CSS/5km/FTP", 24: "CSS/5km/FTP", 25: "Generalprobe", 29: "RENNEN"}.get(w, "")
        tot = "-" if w == 29 else hmm(total)
        rows.append(" & ".join([wshort(w), mon.strftime("%d.%m.%y"), esc(ph), tag, tot, hmm(agg["swim"]),
                                hmm(agg["bike"]), hmm(agg["run"]), hmm(agg["gym"]), test]) + r" \\")
    return "\n".join(rows)
