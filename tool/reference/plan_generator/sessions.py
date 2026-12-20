"""Einheiten-Bausteine. Jede Einheit: dict(slot, kind, title, minutes, steps, meters)."""

# Wochenindex: V0..V3 = -4..-1, Hauptplan 1..29
DELOAD = {4, 8, 12, 16, 20, 24}
TESTWEEKS = {8, 16, 24}


def S(slot, kind, title, minutes, steps, meters=None):
    return dict(slot=slot, kind=kind, title=title, minutes=minutes, steps=steps, meters=meters)


# ============================================================
# MORGENROUTINE
# ============================================================

MR_LEVELS = {
    1: dict(plank=(2, 20), side=("auf den Knien", 2, 15), bridge=("beidbeinig", 2, 12), dead=(2, 6),
            calf=("beidbeinig", 2, 12), bal=(2, 20, "Augen offen"), extra=None),
    2: dict(plank=(2, 30), side=("auf den Knien", 2, 20), bridge=("beidbeinig", 2, 15), dead=(2, 8),
            calf=("beidbeinig", 2, 15), bal=(2, 30, "Augen offen"), extra=None),
    3: dict(plank=(3, 30), side=("gestreckt (Füße)", 2, 20), bridge=("einbeinig", 2, 8), dead=(3, 8),
            calf=("einbeinig", 2, 10), bal=(2, 30, "Augen offen, auf Kissen"), extra=None),
    4: dict(plank=(3, 40), side=("gestreckt", 3, 25), bridge=("einbeinig", 2, 10), dead=(3, 10),
            calf=("einbeinig", 2, 12), bal=(2, 20, "Augen geschlossen"), extra=None),
    5: dict(plank=(3, 50), side=("gestreckt", 3, 30), bridge=("einbeinig", 3, 10), dead=(3, 10),
            calf=("einbeinig, 3 s absenken", 3, 12), bal=(2, 30, "Augen geschlossen"),
            extra=("Copenhagen Plank kurz (Knie auf Bank)", 2, "15 s je Seite")),
    6: dict(plank=(3, 60), side=("gestreckt", 3, 35), bridge=("einbeinig", 3, 12), dead=(3, 12),
            calf=("einbeinig, 3 s absenken", 3, 15), bal=(2, 30, "Augen geschlossen"),
            extra=("Copenhagen Plank kurz", 2, "20 s je Seite")),
    7: dict(plank=(2, 60), side=("gestreckt mit 10 Hüftsenkungen", 3, 40), bridge=("einbeinig", 3, 12),
            dead=(3, 12), calf=("einbeinig, 3 s absenken", 3, 15), bal=(2, 30, "Augen geschlossen"),
            extra=("Plank mit Schulter-Taps", 2, "20 Taps")),
}


def mr_level(w):
    if w in (-4, -3):
        return 1
    if w in (-2, -1):
        return 2
    if 1 <= w <= 4:
        return 3
    if 5 <= w <= 8:
        return 4
    if 9 <= w <= 12:
        return 5
    if 13 <= w <= 20:
        return 6
    if 21 <= w <= 27:
        return 7
    return 5


def morgenroutine(w, walk=0, slot="Morgens"):
    L = MR_LEVELS[mr_level(w)]
    red = 1 if (w in DELOAD or w >= 28) else 0

    def n(x):
        return max(1, x - red)

    p, s, b, d, c, bal = L["plank"], L["side"], L["bridge"], L["dead"], L["calf"], L["bal"]
    steps = [
        "Katze-Kuh im Vierfüßlerstand: 10 langsame Wdh",
        "World's Greatest Stretch: 5 Wdh je Seite (je 2 s in der Endposition)",
        f"Glute Bridge {b[0]}: {n(b[1])} x {b[2]} Wdh{' je Bein' if 'einbeinig' in b[0] else ''}, 2 s oben halten, 30 s Pause",
        f"**Unterarmstütz (Plank): {n(p[0])} x {p[1]} s halten**, 30 s Pause",
        f"Seitstütz {s[0]}: {n(s[1])} x {s[2]} s je Seite, 30 s Pause",
        f"Dead Bug: {n(d[0])} x {d[1]} Wdh je Seite, langsam, Lendenwirbel bleibt am Boden",
        f"Wadenheben {c[0]} an Treppenstufe: {n(c[1])} x {c[2]} Wdh{' je Bein' if 'einbeinig' in c[0] else ''}",
        f"Einbeinstand {bal[2]}: {bal[0]} x {bal[1]} s je Bein",
    ]
    if L["extra"]:
        e = L["extra"]
        steps.append(f"{e[0]}: {n(e[1])} x {e[2]}")
    mins = 15
    if walk:
        steps.append(f"**Danach {walk} min zügig gehen** (Tempo: Sprechen geht, aber du merkst die Atmung)")
        mins += walk
    return S(slot, "routine", "Morgenroutine (Mobility + Core)", mins, steps)


def mr_short(slot="Morgens"):
    return S(slot, "routine", "Kurz-Aktivierung vor dem Rad", 8, [
        "Katze-Kuh: 10 Wdh",
        "World's Greatest Stretch: 3 Wdh je Seite",
        "Glute Bridge beidbeinig: 1 x 15",
        "Beinpendel vor/zurück und seitlich: je 10 pro Bein",
        "Kniebeugen ohne Gewicht: 2 x 10",
    ])


def regeneration(slot="Abends"):
    return S(slot, "routine", "Regeneration: Dehnen", 15, [
        "Wadendehnung an der Wand (Knie gestreckt, dann gebeugt): je 2 x 30 s pro Bein",
        "Oberschenkel-Rückseite im Stehen (Ferse auf Stufe): 2 x 30 s je Bein",
        "Hüftbeuger im Halbknien: 2 x 30 s je Seite",
        "Taube (Pigeon) am Boden: 60 s je Seite",
        "Open Book (Brustwirbelsäule) in Seitlage: 8 Wdh je Seite",
        "Falls vorhanden: Faszienrolle Waden, Oberschenkel vorne/hinten: je 60 s",
    ])


# ============================================================
# KRAFT (GYM)
# ============================================================

def gym_phase(w):
    if w <= 4:
        return "AA"
    if w <= 12:
        return "MS"
    if w <= 20:
        return "PW"
    return "ER"


RIR_TXT = {
    "AA": "Gewicht so wählen, dass nach der letzten Wdh noch 3 saubere Wdh möglich wären (RIR 3). Technik vor Gewicht.",
    "MS": "Gewicht so wählen, dass nach der letzten Wdh noch 2 saubere Wdh möglich wären (RIR 2).",
    "PW": "Schwere Übungen RIR 2. Explosive Übungen und Sprünge maximal schnell, sofort abbrechen, wenn die Technik oder Landung unsauber wird.",
    "ER": "Erhaltung: RIR 3. Nicht bis zur Erschöpfung, du sollst danach frisch rausgehen.",
}

PROG_TXT = "Steigerung: Hast du alle Sätze mit der Ziel-Wdh und Reserve geschafft, nächstes Mal +2,5 kg (Oberkörper +1-2 kg). Gewichte notieren."


def gym_a(w):
    ph = gym_phase(w)
    deload = w in DELOAD or w >= 28
    if w <= -3:
        sets = 2
    elif w <= -1:
        sets = 2
    else:
        sets = 3
    if ph == "AA":
        s = 2 if (deload or w <= -1) else 3
        ex = [
            "Aufwärmen: 5 min Rudergerät locker, 2 x 10 Kniebeugen ohne Gewicht, 10 Hüftbeugen mit Stab am Rücken",
            f"1. Goblet Squat (Kurzhantel vor der Brust): {s} x 12, Pause 75 s",
            f"2. Rumänisches Kreuzheben mit Kurzhanteln: {s} x 12, Pause 75 s",
            f"3. Ausfallschritt rückwärts mit Kurzhanteln: {max(2, s - 1)} x 10 je Bein, Pause 60 s",
            f"4. Beinbeuger liegend (Maschine): {max(2, s - 1)} x 12, Pause 60 s",
            f"5. Wadenheben stehend (Maschine oder Stufe + KH), 3 s absenken: {s} x 15, Pause 45 s",
            f"6. Pallof Press am Kabelzug: {max(2, s - 1)} x 12 je Seite, Pause 45 s",
        ]
        mins = 35 if w < 0 else 45
    elif ph == "MS":
        heavy = w >= 9
        s = 2 if deload else (4 if heavy else 3)
        sq = "4 x 5" if (heavy and not deload) else f"{s} x 8" if not heavy else "2 x 5"
        rdl = "4 x 6" if (heavy and not deload) else f"{s} x 8" if not heavy else "2 x 6"
        ex = [
            "Aufwärmen: 5 min Rad locker, dann 2 Aufwärmsätze Kniebeuge (10 Wdh leere Stange, 5 Wdh ca. 60 %)",
            f"1. Kniebeuge mit Langhantel (alternativ Goblet Squat schwer): {sq}, Pause 2:30 min",
            f"2. Rumänisches Kreuzheben Langhantel: {rdl}, Pause 2:00 min",
            f"3. Bulgarian Split Squat mit Kurzhanteln: {2 if deload else 3} x {6 if heavy else 8} je Bein, Pause 90 s",
            f"4. Hip Thrust Langhantel: {2 if deload else 3} x {8 if heavy else 10}, Pause 90 s",
            f"5. Wadenheben stehend schwer: {2 if deload else 3} x 10, danach Wadenheben sitzend 2 x 15, Pause 60 s",
            f"6. Pallof Press: {2 if deload else 3} x 10 je Seite, Pause 45 s",
        ]
        mins = 50 if not deload else 35
    elif ph == "PW":
        s = 2 if deload else 3
        ex = [
            "Aufwärmen: 5 min Rad, 2 Aufwärmsätze Kniebeuge, 10 Hampelmänner, 2 x 5 Pogo-Sprünge",
            f"1. Kniebeuge Langhantel {s} x 5 (RIR 2), **direkt danach 5 Box Jumps** (Kasten ca. Kniehöhe, runtersteigen), Pause 2:30 min",
            f"2. Rumänisches Kreuzheben: {s} x 6, Pause 2:00 min",
            f"3. Step-up auf Kasten (Kniehöhe) mit Kurzhanteln: {s} x 8 je Bein, Pause 90 s",
            f"4. Pogo-Sprünge (nur Fußgelenk, Knie fast gestreckt, schnell): {s} x 20, Pause 60 s",
            f"5. Wadenheben einbeinig mit Kurzhantel: {s} x 10 je Bein, Pause 60 s",
            f"6. Holzhacker am Kabel (hoch nach tief): {s} x 10 je Seite, Pause 45 s",
        ]
        mins = 40 if not deload else 30
    else:  # ER
        s = 1 if (deload or w >= 28) else 2
        ex = [
            "Aufwärmen: 5 min Rad, 1 Aufwärmsatz Kniebeuge",
            f"1. Kniebeuge Langhantel: {s} x 5 (RIR 3), Pause 2:00 min",
            f"2. Rumänisches Kreuzheben: {s} x 6, Pause 2:00 min",
            f"3. Step-up auf Kasten: {s} x 6 je Bein, Pause 60 s",
            f"4. Pogo-Sprünge: {s} x 20, Pause 60 s",
            f"5. Wadenheben einbeinig: {s} x 12 je Bein",
        ]
        mins = 30 if not deload else 20
    ex.append(RIR_TXT[ph])
    if ph != "ER":
        ex.append(PROG_TXT)
    return S("Abends", "gym", "Kraft A - Beine + Rumpf (Gym)", mins, ex)


def gym_b(w):
    ph = gym_phase(w)
    deload = w in DELOAD or w >= 28
    if ph == "AA":
        s = 2 if (deload or w <= -1) else 3
        ex = [
            "Aufwärmen: 5 min Rudergerät, 10 Armkreisen vor/zurück, 10 Wandengel (Wall Slides)",
            f"1. Latzug zur Brust: {s} x 12, Pause 75 s",
            f"2. Liegestütze (Hände auf Bank, falls 10 am Boden nicht sauber gehen): {s} x 10, Pause 60 s",
            f"3. Rudern sitzend am Kabel: {s} x 12, Pause 75 s",
            f"4. Kurzhantel-Schulterdrücken sitzend: {max(2, s - 1)} x 12, Pause 60 s",
            f"5. Face Pulls am Kabel (Seil, auf Augenhöhe): {max(2, s - 1)} x 15, Pause 45 s",
            f"6. Seitliches Gehen mit Miniband über den Knien: {max(2, s - 1)} x 15 Schritte je Richtung",
            f"7. Bird Dog: {max(2, s - 1)} x 8 je Seite, 3 s halten",
        ]
        mins = 35 if w < 0 else 45
    elif ph == "MS":
        s = 2 if deload else (4 if w >= 9 else 3)
        ex = [
            "Aufwärmen: 5 min Rudergerät, 10 Wandengel, 1 Aufwärmsatz Latzug",
            f"1. Klimmzüge (Band oder Maschine zur Unterstützung; alternativ Latzug schwer): {s} x 6, Pause 2:00 min",
            f"2. Kurzhantel-Bankdrücken: {min(s, 3)} x 8, Pause 2:00 min",
            f"3. Langhantel-Rudern vorgebeugt: {min(s, 3)} x 8, Pause 2:00 min",
            f"4. Einarmiges Kurzhantel-Rudern auf Bank: {2 if deload else 3} x 10 je Seite, Pause 60 s",
            f"5. Face Pulls: {2 if deload else 3} x 15, Pause 45 s",
            f"6. Farmer's Walk mit schweren Kurzhanteln: {2 if deload else 3} x 30 m, Pause 60 s",
            f"7. Kabel-Rotation (Woodchop tief nach hoch): {2 if deload else 3} x 10 je Seite",
        ]
        mins = 50 if not deload else 35
    elif ph == "PW":
        s = 2 if deload else 3
        ex = [
            "Aufwärmen: 5 min Rudergerät, 10 Wandengel",
            f"1. Klimmzüge (so wenig Unterstützung wie möglich): {s} x 6, Pause 2:00 min",
            f"2. Medizinball-Slams (4-6 kg): {s} x 8, Pause 60 s",
            f"3. Explosive Liegestütze (Hände heben kurz ab, sonst schnell hochdrücken): {s} x 8, Pause 90 s",
            f"4. Straight-Arm-Pulldown am Kabel (Schwimmzug, Arme fast gestreckt): {s} x 12, Pause 60 s",
            f"5. Face Pulls: {s} x 15, Pause 45 s",
            f"6. Suitcase Carry (eine schwere KH, aufrecht gehen): {s} x 30 m je Seite",
        ]
        mins = 35 if not deload else 25
    else:
        s = 1 if (deload or w >= 28) else 2
        ex = [
            "Aufwärmen: 5 min Rudergerät, 10 Wandengel",
            f"1. Klimmzüge: {s} x 5, Pause 2:00 min",
            f"2. Straight-Arm-Pulldown: {s} x 12, Pause 60 s",
            f"3. Face Pulls: {s} x 15, Pause 45 s",
            f"4. Suitcase Carry: {s} x 30 m je Seite",
        ]
        mins = 25 if not deload else 20
    ex.append(RIR_TXT[ph])
    if ph != "ER":
        ex.append(PROG_TXT)
    return S("Abends", "gym", "Kraft B - Oberkörper + Rumpf (Gym)", mins, ex)


# ============================================================
# SCHWIMMEN
# ============================================================

DRILLS = [
    "Abschlagschwimmen (Catch-up)", "Faustschwimmen", "Einarmig (25 rechts / 25 links)",
    "6-1-6 Seitlage-Beinschlag", "Reißverschluss (Daumen an der Körperseite hochziehen)",
    "Scullen vorne (Paddeln mit gestreckten Armen)", "Wasserball-Kraul (Kopf über Wasser, Sighting)",
]

A = "@ A-Tempo (CSS+8 s/100 m)"
R = "@ Renntempo (CSS+3 s/100 m)"


def _swim(title, parts, slot="Abends", note=None):
    """parts: list of (block_name, [(reps, dist, text)])"""
    steps, total = [], 0
    for name, sets in parts:
        for reps, dist, txt in sets:
            total += reps * dist
            amount = f"{reps} x {dist} m" if reps > 1 else f"{dist} m"
            steps.append(f"**{name}:** {amount} {txt}")
    if note:
        steps.append(note)
    mins = round(total / 100 * 1.9 + 5)
    return S(slot, "swim", f"{title} - {total} m", mins, steps, meters=total)


def css_test(w, slot="Abends"):
    return _swim("Schwimmen: CSS-Test", [
        ("Einschwimmen", [(1, 400, "locker, 3er-Atmung"), (4, 50, "steigernd (1 locker bis 4 zügig), 15 s Pause"),
                          (1, 200, "ganz locker")]),
        ("TEST 1", [(1, 400, "**maximal gleichmäßig, Zeit stoppen = T400** (Abstoß vom Rand)")]),
        ("Pause", [(1, 200, "ganz locker Rücken/Brust, dann 2 min am Rand")]),
        ("TEST 2", [(1, 200, "**maximal, Zeit stoppen = T200**")]),
        ("Ausschwimmen", [(1, 300, "locker")]),
    ], slot, note="Auswertung: CSS pro 100 m = (T400 - T200) / 2. Beispiel: T400 = 6:40, T200 = 3:05 ergibt (400 s - 185 s) / 2 = 107,5 s = 1:48/100 m. Wert in die Werte-Karte eintragen.")


S1_MAIN = {
    -2: [(4, 200, A + ", 20 s Pause, 3er-Atmung")],
    -1: [(3, 300, A + ", 30 s Pause; Nr. 2 mit Pullbuoy")],
    1: [(5, 200, A + ", 20 s Pause; Nr. 2 und 4 mit Pullbuoy")],
    2: [(3, 400, A + ", 30 s Pause; Nr. 2 mit Pullbuoy")],
    3: [(2, 600, A + ", 45 s Pause; 3er-Atmung durchgehend")],
    4: [(4, 150, A + ", 20 s Pause")],
    5: [(6, 200, A + ", 20 s Pause; Nr. 3 und 6 mit Pullbuoy")],
    6: [(4, 300, A + ", 30 s Pause"), (4, 50, "schnell (CSS-5 s), 30 s Pause")],
    7: [(3, 500, A + ", 40 s Pause; Nr. 2 mit Pullbuoy + Paddles")],
    9: [(2, 800, A + ", 60 s Pause; jeweils 2. Hälfte mit Pullbuoy")],
    10: [(5, 300, A + ", 20 s Pause; Nr. 2 und 4 mit Pullbuoy + Paddles"), (4, 50, "schnell, 30 s Pause")],
    11: [(1, 1200, A + " durchgehend; ab 600 m alle 9 Züge Kopf heben (Sighting)"), (4, 100, "@ CSS, 20 s Pause")],
    12: [(6, 150, A + ", 20 s Pause")],
    13: [(3, 600, A + ", 40 s Pause; Nr. 2 mit Pullbuoy + Paddles")],
    14: [(2, 1000, A + ", 60 s Pause; Sighting alle 9 Züge")],
    15: [(1, 1500, A + " durchgehend, 3er-Atmung, Sighting alle 9 Züge"), (4, 50, "schnell, 30 s Pause")],
    17: [(4, 500, R + ", 30 s Pause; Nr. 3 mit Pullbuoy")],
    18: [(2, 1000, R + ", 60 s Pause"), (4, 50, "25 m Startsprint + 25 m Renntempo, 30 s Pause")],
    19: [(1, 1800, R + " durchgehend; ab 1000 m Sighting alle 8 Züge")],
    20: [(6, 200, A + ", 20 s Pause")],
    21: [(1, 2000, "**Rennsimulation:** erste 100 m zügig (CSS), dann Renntempo, Sighting alle 8 Züge")],
    22: [(3, 700, R + ", 30 s Pause")],
    23: [(1, 2000, R + " durchgehend"), (4, 100, "@ CSS, 15 s Pause")],
    25: [(2, 1000, "**Freiwasser mit Neo** " + R + ", 2 min Pause am Ufer (Wasser unter 16 Grad: Halle 5 x 400 m " + R + ", 30 s Pause)")],
    26: [(1, 2000, "**Freiwasser mit Neo**, Rennsimulation: erste 200 m zügig, dann Renntempo (Wasser unter 16 Grad: Halle 2000 m " + R + ")")],
    27: [(1, 1500, "**Freiwasser mit Neo** " + R), (4, 100, "Tempowechsel 50 m schnell / 50 m Renntempo, 20 s Pause")],
    28: [(1, 800, R), (6, 100, R + ", 20 s Pause")],
}

S2_MAIN = {
    -3: [(8, 100, "@ CSS+5 s (Wert vom Montag), 20 s Pause")],
    -4: [(6, 100, "RPE 5 (ruhig, gleichmäßig), 3er-Atmung, 30 s Pause"), (4, 25, "schnell RPE 8, 40 s Pause")],
    -2: [(8, 100, "@ CSS, 20 s Pause")],
    -1: [(10, 100, "@ CSS, 20 s Pause")],
    1: [(6, 150, "@ CSS, 20 s Pause")],
    2: [(12, 100, "@ CSS, 15 s Pause")],
    3: [(5, 200, "@ CSS+2 s, 20 s Pause")],
    4: [(6, 100, "@ CSS, 20 s Pause")],
    5: [(4, 300, "@ CSS+2 s, 30 s Pause")],
    6: [(12, 100, "@ CSS, 15 s Pause; nach je 4 Wdh 60 s Pause")],
    7: [(3, 400, "@ CSS+3 s, 30 s Pause")],
    8: [(8, 100, "@ CSS (neuer Wert vom Montag), 20 s Pause")],
    9: [(10, 150, "@ CSS, 15 s Pause")],
    10: [(4, 400, "@ CSS+2 s, 30 s Pause; Nr. 2 und 4 mit Paddles")],
    11: [(5, 300, "@ CSS, 20 s Pause")],
    12: [(6, 150, "@ CSS, 20 s Pause")],
    13: [(3, 500, "@ CSS+3 s, 40 s Pause")],
    14: [(15, 100, "@ CSS, 10 s Pause")],
    15: [(4, 500, "@ CSS+3 s, 40 s Pause")],
    16: [(8, 100, "@ CSS (neuer Wert), 20 s Pause")],
    17: [(6, 300, "@ CSS, 20 s Pause")],
    18: [(12, 150, "@ CSS-2 s, 15 s Pause; nach je 4 Wdh 60 s Pause")],
    19: [(2, 1000, "@ CSS+3 s, 60 s Pause")],
    20: [(6, 150, "@ CSS, 20 s Pause")],
    21: [(10, 200, "@ CSS+2 s, 15 s Pause")],
    22: [(20, 100, "@ CSS, 10 s Pause")],
    23: [(3, 800, "@ CSS+2 s, 45 s Pause")],
    24: [(6, 100, "@ CSS (neuer Wert), 20 s Pause")],
    25: [(8, 250, "@ CSS, 20 s Pause")],
    26: [(5, 400, "@ CSS+1 s, 30 s Pause")],
    27: [(10, 150, "@ CSS-1 s, 20 s Pause")],
    28: [(6, 100, "@ CSS, 20 s Pause"), (4, 50, "Startsprint 15 m Vollgas, dann Renntempo, 30 s Pause")],
}


def drill(w, k=0):
    return DRILLS[(w + 10 + k) % len(DRILLS)]


def swim_s1(w):
    if w in (-3, 8, 16, 24):
        return css_test(w)
    deload = w in DELOAD
    main = S1_MAIN[w]
    ow = w in (25, 26, 27)
    if ow:
        parts = [("Einschwimmen", [(1, 300, "locker im Neo, Gewöhnung an Wasser und Sicht")]),
                 ("Hauptsatz", main),
                 ("Ausschwimmen", [(1, 200, "locker")])]
        return _swim("Schwimmen 1: Freiwasser / Renntempo", parts,
                     note="Nie allein im Freiwasser schwimmen. Bunte Badekappe, ggf. Schwimmboje.")
    parts = [
        ("Einschwimmen", [(1, 300 if not deload else 200, "Kraul locker, 3er-Atmung")]
         + ([(1, 200, "Wechsel 50 m Rücken / 50 m Kraul")] if not deload else [])),
        ("Technik", [(6 if not deload else 4, 50, f"Drill: {drill(w)} (25 m Drill / 25 m sauber Kraul), 20 s Pause")]),
        ("Hauptsatz", main),
        ("Ausschwimmen", [(1, 200, "locker, 100 m Rücken / 100 m Kraul")]),
    ]
    return _swim("Schwimmen 1: Ausdauer + Technik", parts)


def swim_s2(w):
    deload = w in DELOAD
    main = S2_MAIN[w]
    if w <= -4:
        parts = [("Einschwimmen", [(1, 300, "locker, beliebig")]),
                 ("Technik", [(4, 50, "Abschlagschwimmen, 20 s Pause")]),
                 ("Hauptsatz", main),
                 ("Ausschwimmen", [(1, 200, "locker")])]
        return _swim("Schwimmen: Einstieg (Gefühl, noch ohne Tempovorgabe)", parts)
    parts = [
        ("Einschwimmen", [(1, 300, "locker"), (4, 50, "steigernd 1-4, 15 s Pause")]
         + ([(4, 25, "Sprint (RPE 9), 30 s Pause")] if not deload else [])),
        ("Technik", [(4, 50, f"Drill: {drill(w, 3)}, 20 s Pause")]),
        ("Hauptsatz", main),
        ("Ausschwimmen", [(1, 200, "locker")]),
    ]
    return _swim("Schwimmen 2: CSS / Schwelle", parts, slot="Abends")


# ============================================================
# RAD
# ============================================================

def _bike(title, blocks, slot="Abends", note=None, kind="bike"):
    """blocks: list of (reps, on_min, on_txt, off_min, off_txt) oder (min, txt)."""
    steps, total = [], 0
    for b in blocks:
        if len(b) == 2:
            m, t = b
            total += m
            steps.append(f"{fmt_min(m)} {t}")
        else:
            reps, on, ont, off, offt = b
            total += reps * on + reps * off
            if reps == 1:
                steps.append(f"{fmt_min(on)} {ont}" + (f", danach {fmt_min(off)} {offt}" if off else ""))
            else:
                steps.append(f"**{reps} x ({fmt_min(on)} {ont} / {fmt_min(off)} {offt})**")
    if note:
        steps.append(note)
    return S(slot, kind, title, round(total), steps)


def fmt_min(m):
    if m < 1:
        return f"{int(round(m * 60))} s"
    if m == int(m):
        if m >= 60 and m % 60 == 0:
            return f"{int(m // 60)}:00 h"
        if m >= 60:
            return f"{int(m // 60)}:{int(m % 60):02d} h"
        return f"{int(m)} min"
    return f"{int(m)}:{int(round((m - int(m)) * 60)):02d} min"


def z2(w):
    return "Z2 locker (RPE 3-4" + (", 65-75 % FTP" if w >= 5 else "") + "), 85-95 U/min"


def ftp_test(w):
    return _bike("Rad: FTP-Test (Gym-Bike mit Wattanzeige)", [
        (15, "einfahren Z2, letzte 5 min mit 3 x 30 s schnell (110 U/min)"),
        (5, "ganz locker"),
        (20, "**TEST: 20 min so gleichmäßig hart wie möglich.** Erste 3 min bewusst etwas zurückhaltend, letzte 3 min alles. Ø-Watt und Ø-Puls notieren"),
        (10, "ausfahren ganz locker"),
    ], note="Auswertung: FTP = Ø-Watt x 0,95. LTHR Rad = Ø-Puls x 0,95. Ohne Wattanzeige: Ø-Puls und gefahrene km notieren, Rad-Einheiten dann nach Puls.")


BIKE_MI = {
    -4: [(15, "Gym-Bike locker (RPE 3), 85-90 U/min, als Einstieg vor der Kraft")],
    -3: [(10, "einfahren locker"), (5, 1, "schnell kurbeln 100-105 U/min bei leichtem Widerstand", 1, "locker 85 U/min"), (10, "locker")],
    -2: [(10, "einfahren locker"), (3, 5, "zügig RPE 5, 90 U/min", 2, "locker"), (4, "locker")],
    -1: [(10, "einfahren locker"), (3, 6, "zügig RPE 5, 90 U/min", 2, "locker"), (6, "locker")],
    1: [(10, "einfahren locker"), (3, 8, "zügig RPE 5-6, 90 U/min", 3, "locker"), (5, "locker")],
    2: [(10, "einfahren locker"), (3, 10, "zügig RPE 5-6, 90 U/min", 3, "locker"), (5, "locker")],
    3: [(10, "einfahren locker"), (2, 15, "zügig RPE 6, 90 U/min", 4, "locker"), (8, "locker")],
    5: [(10, "einfahren Z2"), (4, 1, "110 U/min leicht", 1, "locker"), (3, 10, "Z3 (76-85 % FTP), 90 U/min", 3, "Z1"), (6, "ausfahren")],
    6: [(10, "einfahren Z2"), (3, 12, "Z3 (80-88 % FTP), 90 U/min", 3, "Z1"), (8, "ausfahren")],
    7: [(10, "einfahren Z2"), (2, 20, "Sweet Spot (88-92 % FTP), 88-92 U/min", 5, "Z1"), (8, "ausfahren")],
    9: [(10, "einfahren Z2"), (3, 12, "Sweet Spot (88-93 % FTP)", 4, "Z1"), (7, "ausfahren")],
    10: [(10, "einfahren Z2"), (4, 10, "90-95 % FTP", 3, "Z1"), (8, "ausfahren")],
    11: [(10, "einfahren Z2"), (2, 20, "90-94 % FTP", 5, "Z1"), (10, "ausfahren")],
    12: [(10, "einfahren Z2"), (3, 8, "Sweet Spot (88-93 % FTP)", 3, "Z1"), (8, "ausfahren")],
    13: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (4, 8, "Schwelle 95-100 % FTP", 4, "Z1"), (10, "ausfahren")],
    14: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (5, 3, "VO2max 110-115 % FTP, 95-100 U/min", 3, "Z1"), (5, "Z1"),
         (2, 10, "90 % FTP", 3, "Z1"), (5, "ausfahren")],
    15: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (3, 12, "Schwelle 95-100 % FTP", 4, "Z1"), (10, "ausfahren")],
    17: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (2, 20, "95-98 % FTP", 6, "Z1"), (10, "ausfahren")],
    18: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (6, 3, "115 % FTP", 3, "Z1"), (5, "Z1"), (15, "Renn-Watt (75-80 % FTP), Aeroposition"), (8, "ausfahren")],
    19: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (3, 15, "93-97 % FTP", 5, "Z1"), (8, "ausfahren")],
    20: [(10, "einfahren Z2"), (3, 8, "95 % FTP", 3, "Z1"), (8, "ausfahren")],
    21: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (4, 12, "95-100 % FTP", 4, "Z1"), (6, "ausfahren")],
    22: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (2, 25, "90-95 % FTP", 5, "Z1"), (8, "ausfahren")],
    23: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (5, 4, "110 % FTP", 3, "Z1"), (5, "Z1"), (20, "Renn-Watt, Aeroposition"), (8, "ausfahren")],
    25: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (3, 15, "95 % FTP", 5, "Z1"), (8, "ausfahren")],
    26: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (2, 20, "95-100 % FTP", 5, "Z1"), (8, "ausfahren")],
    27: [(12, "einfahren Z2, darin 3 x 30 s schnell"), (4, 10, "95 % FTP", 3, "Z1"), (10, "ausfahren")],
    28: [(10, "einfahren Z2"), (3, 8, "Renn-Watt, letzte 2 min 95 % FTP", 3, "Z1"), (8, "ausfahren")],
}


def bike_mi(w):
    if w in (4, 8, 16, 24):
        return ftp_test(w)
    blocks = BIKE_MI[w]
    title = "Rad: Gym-Bike Intervalle" if w > -4 else "Rad: Gym-Bike Einstieg"
    note = None
    if w <= 3:
        note = "Noch keine FTP: Intensität nach Gefühl. RPE 5-6 = du atmest deutlich, kurze Sätze gehen noch."
    elif w >= 13:
        note = "Ab Woche 13 gerne auf dem eigenen Rennrad auf der Rolle, falls vorhanden; sonst Gym-Bike."
    return _bike(title, blocks, note=note)


# Lange Ausfahrt Samstag: (draußen_min, [Zusatz-Intervalle], koppel_min, koppel_txt)
BIKE_SA = {
    -4: (30, None), -3: (40, None), -2: (45, None), -1: (50, None),
    1: (60, None), 2: (70, None), 3: (75, None), 4: (50, None),
    5: (80, None), 6: (90, None), 7: (100, None), 8: (60, None),
    9: (90, None), 10: (120, None), 11: (135, None), 12: (90, None),
    13: (135, (2, 15)), 14: (150, (2, 20)), 15: (150, (3, 20)), 16: (105, None),
    17: (165, (2, 30)), 18: (165, (3, 25)), 19: (180, (2, 40)), 20: (105, None),
    21: (180, (3, 30)), 22: (180, (1, 60)), 23: (180, (2, 45)), 24: (120, None),
    25: (150, (1, 90)), 26: (180, (2, 45)), 27: (150, (2, 30)), 28: (90, (3, 10)),
}


def bike_sa(w):
    mins, ints = BIKE_SA[w]
    outdoor_possible = w >= 10
    steps = []
    if not outdoor_possible:
        steps.append(f"**{fmt_min(mins)} Gym-Bike {z2(w)}**")
        steps.append("Alle 10 min für 1 min aufstehen oder Position wechseln. Trinkflasche mitnehmen.")
        if w >= 5:
            steps.append("Ab 60 min: 30-40 g Kohlenhydrate pro Stunde (Banane, Riegel, Iso).")
    else:
        indoor = round(mins * 0.8 / 5) * 5
        if ints:
            reps, ilen = ints
            steps.append(f"**Draußen {fmt_min(mins)}** flach, {z2(w)}")
            steps.append(f"Darin nach 30 min Einfahren: **{reps} x {fmt_min(ilen)} @ Renn-Watt (75-80 % FTP) bzw. Puls 87-92 % LTHR Rad, in Aeroposition**, dazwischen 10 min Z2")
        else:
            steps.append(f"**Draußen {fmt_min(mins)}** flach, {z2(w)}")
        steps.append(f"Bei Regen, Glätte oder unter 3 Grad: **Gym-Bike/Rolle {fmt_min(indoor)}** mit denselben Intervallen")
        if w >= 13:
            steps.append("Verpflegung: 60-80 g Kohlenhydrate pro Stunde, 500-750 ml pro Stunde. Rennverpflegung testen.")
        else:
            steps.append("Verpflegung: ab 60 min 40-60 g Kohlenhydrate pro Stunde, 500 ml pro Stunde.")
    title = "Rad: Lange Ausfahrt" if outdoor_possible else "Rad: Grundlage (Gym-Bike)"
    return S("Vormittags", "bike", title, mins, steps)


def bike_extra_di(w):
    m = {9: 20, 10: 20, 11: 20, 13: 20, 14: 25, 15: 25}.get(w)
    if not m:
        return None
    return S("Abends", "bike", "Rad: Gym-Bike locker nach der Kraft", m,
             [f"{m} min {z2(w)}, letzte 5 min 100 U/min leicht"])


# ============================================================
# LAUFEN
# ============================================================

def E(w):
    return "locker (RPE 3-4, ganze Sätze sprechen möglich)" if w <= 8 else "@ E-Pace, Puls Z1-Z2"


def rw(reps, run_s, walk_s, w):
    on, off = run_s / 60, walk_s / 60
    tot = 5 + reps * (on + off) + 5
    steps = [
        "5 min zügig gehen",
        f"**{reps} x ({fmt_min(on)} laufen / {fmt_min(off)} gehen)**, Laufen {E(w)}",
        "5 min gehen",
    ]
    return round(tot), steps


def easy(mins, w, strides=0, abc=False, rpart=None):
    steps, tot = [], mins
    if abc:
        steps.append("Lauf-ABC (8 min): Fußgelenksarbeit, Skippings, Anfersen, Hopserlauf je 2 x 20 m, 2 Steigerungen über 80 m")
        tot += 8
    if rpart:
        steps.append(f"**{mins} min Dauerlauf**, davon die letzten {rpart} min @ R-Pace (Renn-Pace), Rest {E(w)}")
    else:
        steps.append(f"**{mins} min Dauerlauf {E(w)}**")
    if strides:
        steps.append(f"Danach {strides} x 15-20 s Steigerungslauf (locker beschleunigen bis ca. 90 %), 60-90 s gehen")
        tot += strides * 1.75
    return round(tot), steps


def struct(w, wu, blocks, cd, abc=False, title_hint=None):
    steps, tot = [], wu + cd
    if abc:
        steps.append("Lauf-ABC (8 min): Fußgelenksarbeit, Skippings, Anfersen, Hopserlauf je 2 x 20 m, 2 Steigerungen über 80 m")
        tot += 8
    steps.append(f"{wu} min einlaufen {E(w)}")
    for reps, on, ontxt, off, offtxt in blocks:
        tot += reps * on + max(0, reps - 1) * off if reps > 1 else on
        if reps > 1:
            steps.append(f"**{reps} x {ontxt}**, Pause {offtxt}")
        else:
            steps.append(f"**{ontxt}**")
    steps.append(f"{cd} min auslaufen {E(w)}")
    return round(tot), steps


def test5k(w):
    return 47, [
        "15 min einlaufen locker, darin 3 x 20 s Steigerung",
        "**5-km-TEST:** flache Strecke (ideal: 400-m-Bahn = 12,5 Runden, oder flacher Rundkurs). Erster km kontrolliert, ab km 4 alles geben. **Zeit und Ø-Puls notieren.**",
        "10 min auslaufen sehr locker",
        "Auswertung: 5-km-Zeit in der Lauf-Tabelle suchen und E-, R-, T-, I-Pace in die Werte-Karte übertragen. LTHR Laufen = Ø-Puls des Tests.",
    ]


def koppel(mins, w, rmin=0):
    if rmin:
        txt = [f"**Direkt nach dem Rad (Wechsel max. 3 min): {mins} min Koppellauf**, die ersten {mins - rmin} min {E(w)}, dann **{rmin} min @ R-Pace**"]
    else:
        txt = [f"**Direkt nach dem Rad (Wechsel max. 3 min): {mins} min Koppellauf {E(w)}**",
               "Ziel: Kurze, schnelle Schritte, die ersten 3 min fühlen sich schwer an, das ist normal."]
    if w <= 8:
        txt.append("Im Gym: auf dem Laufband (1 % Steigung) oder direkt draußen.")
    return S("Vormittags", "brick", "Koppellauf", mins, txt)


def run(slot, title, mt):
    m, steps = mt
    return S(slot, "run", title, m, steps)


I_ = "@ I-Pace"
T_ = "@ T-Pace"
R_ = "@ R-Pace"


def runs_for_week(w):
    """Liefert dict day->Session für Di, Mi, Do, So und Koppel-Dauer für Sa."""
    r = {}
    K = None
    if w == -4:
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(8, 60, 120, w))
        r["So"] = run("Morgens", "Lauf: Gehen/Laufen", rw(8, 60, 120, w))
    elif w == -3:
        r["Di"] = run("Morgens", "Lauf: Gehen/Laufen", rw(8, 90, 90, w))
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(8, 90, 90, w))
        r["So"] = run("Morgens", "Lauf: Gehen/Laufen", rw(6, 120, 120, w))
    elif w == -2:
        r["Di"] = run("Morgens", "Lauf: Gehen/Laufen", rw(6, 180, 120, w))
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(6, 180, 120, w))
        r["So"] = run("Morgens", "Lauf: Gehen/Laufen", rw(5, 240, 120, w))
    elif w == -1:
        r["Di"] = run("Morgens", "Lauf: Gehen/Laufen", rw(5, 240, 90, w))
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(5, 240, 90, w))
        r["So"] = run("Morgens", "Lauf: Gehen/Laufen", rw(4, 360, 120, w))
    elif w == 1:
        r["Di"] = run("Morgens", "Lauf: Gehen/Laufen", rw(4, 360, 90, w))
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(4, 360, 90, w))
        r["So"] = run("Morgens", "Lauf: Lang (Gehen/Laufen)", rw(4, 480, 120, w))
    elif w == 2:
        r["Di"] = run("Morgens", "Lauf: Gehen/Laufen", rw(3, 480, 90, w))
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(3, 480, 90, w))
        r["So"] = run("Morgens", "Lauf: Lang (Gehen/Laufen)", rw(3, 600, 120, w))
    elif w == 3:
        r["Di"] = run("Morgens", "Lauf: Gehen/Laufen", rw(3, 600, 90, w))
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(2, 720, 120, w))
        r["So"] = run("Morgens", "Lauf: Lang (Gehen/Laufen)", rw(2, 900, 120, w))
    elif w == 4:
        r["Di"] = run("Morgens", "Lauf: Gehen/Laufen", rw(2, 600, 120, w))
        r["Do"] = run("Morgens", "Lauf: Gehen/Laufen", rw(3, 480, 120, w))
        m, st = easy(20, w)
        r["So"] = run("Morgens", "Lauf: MEILENSTEIN 20 min am Stück", (m + 10, ["5 min gehen"] + st + ["5 min gehen", "Wenn es nicht klappt: 2 x 10 min mit 2 min Gehpause. Kein Drama."]))
    elif w == 5:
        r["Di"] = run("Morgens", "Lauf: Dauerlauf + Steigerungen", easy(25, w, strides=4))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(25, w))
        K = (8, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(35, w))
    elif w == 6:
        r["Di"] = run("Morgens", "Lauf: Dauerlauf + Steigerungen", easy(30, w, strides=4))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(30, w))
        K = (10, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(40, w))
    elif w == 7:
        r["Di"] = run("Morgens", "Lauf: Dauerlauf + Steigerungen", easy(30, w, strides=6))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(35, w))
        K = (12, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(45, w))
    elif w == 8:
        r["Di"] = run("Morgens", "Lauf: 5-km-TEST", test5k(w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(25, w))
        K = (8, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(35, w))
    elif w == 9:
        m, st = easy(25, w, abc=True)
        st.append("**6 x 20 s Bergsprint** (Steigung 6-8 %: Brücke, Deich oder Laufband 7 %), kräftig aber locker, zurück gehen (ca. 90 s)")
        st.append("5 min auslaufen")
        r["Di"] = run("Morgens", "Lauf: Lauf-ABC + Bergsprints", (m + 14, st))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf + Steigerungen", easy(35, w, strides=4))
        K = (12, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(50, w))
    elif w == 10:
        r["Di"] = run("Morgens", "Lauf: Fahrtspiel", struct(w, 10, [(6, 1, "1 min " + T_, 2, "2 min locker traben")], 10))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(40, w))
        K = (15, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(55, w))
    elif w == 11:
        r["Di"] = run("Morgens", "Lauf: Tempowechsel", struct(w, 10, [(5, 2, "2 min " + T_, 2, "2 min locker traben")], 10, abc=True))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf + Steigerungen", easy(40, w, strides=4))
        K = (15, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(60, w))
    elif w == 12:
        r["Di"] = run("Morgens", "Lauf: Tempowechsel (Entlastung)", struct(w, 10, [(4, 2, "2 min " + T_, 2, "2 min locker traben")], 6))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(30, w))
        K = (10, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(45, w))
    elif w == 13:
        r["Di"] = run("Morgens", "Lauf: Schwelle", struct(w, 15, [(3, 5, "5 min " + T_, 2, "2 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(20, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf + Steigerungen", easy(35, w, strides=4))
        K = (15, 5)
        r["So"] = run("Morgens", "Lauf: Lang", easy(55, w))
    elif w == 14:
        r["Di"] = run("Morgens", "Lauf: Schwelle", struct(w, 15, [(3, 6, "6 min " + T_, 2, "2 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(25, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(45, w, rpart=10))
        K = (20, 10)
        r["So"] = run("Morgens", "Lauf: Lang", easy(60, w))
    elif w == 15:
        r["Di"] = run("Morgens", "Lauf: Intervalle", struct(w, 15, [(6, 3.6, "800 m " + I_, 2.5, "400 m traben (ca. 2:30 min)")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(25, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(45, w, rpart=15))
        K = (25, 15)
        r["So"] = run("Morgens", "Lauf: Lang", easy(65, w))
    elif w == 16:
        r["Di"] = run("Morgens", "Lauf: 5-km-TEST", test5k(w))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(20, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(35, w))
        K = (15, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(55, w))
    elif w == 17:
        r["Di"] = run("Morgens", "Lauf: Schwelle", struct(w, 15, [(2, 12, "12 min " + T_, 3, "3 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(30, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(50, w, rpart=20))
        K = (25, 15)
        r["So"] = run("Morgens", "Lauf: Lang", easy(75, w))
    elif w == 18:
        r["Di"] = run("Morgens", "Lauf: Intervalle", struct(w, 15, [(5, 4.4, "1000 m " + I_, 2.5, "2:30 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(30, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(50, w, rpart=25))
        K = (30, 20)
        r["So"] = run("Morgens", "Lauf: Lang", easy(80, w))
    elif w == 19:
        r["Di"] = run("Morgens", "Lauf: Schwelle", struct(w, 15, [(3, 10, "10 min " + T_, 2, "2 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(30, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(50, w, rpart=25))
        K = (30, 20)
        r["So"] = run("Morgens", "Lauf: Lang", easy(85, w))
    elif w == 20:
        r["Di"] = run("Morgens", "Lauf: Kurze Intervalle (Entlastung)", struct(w, 10, [(6, 1.8, "400 m " + I_, 1.5, "200 m traben")], 10))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(25, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(40, w))
        K = (15, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(60, w))
    elif w == 21:
        r["Di"] = run("Morgens", "Lauf: Schwelle lang", struct(w, 15, [(3, 9, "2 km " + T_, 2.5, "2:30 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(25, w))
        r["Do"] = run("Morgens", "Lauf: Renn-Pace-Blöcke", struct(w, 10, [(2, 15, "15 min " + R_, 3, "3 min locker")], 10))
        K = (35, 25)
        r["So"] = run("Morgens", "Lauf: Lang mit Endbeschleunigung", easy(90, w, rpart=20))
    elif w == 22:
        r["Di"] = run("Morgens", "Lauf: Intervalle", struct(w, 15, [(5, 4.4, "1000 m " + I_, 2, "2 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(30, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(50, w, rpart=30))
        K = (35, 30)
        r["So"] = run("Morgens", "Lauf: Lang", easy(85, w))
    elif w == 23:
        r["Di"] = run("Morgens", "Lauf: Schwelle", struct(w, 15, [(3, 10, "10 min " + T_, 2, "2 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(25, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(40, w))
        K = (40, 30)
        r["So"] = run("Morgens", "Lauf: Lang mit Endbeschleunigung (längster Lauf)", easy(95, w, rpart=25))
    elif w == 24:
        r["Di"] = run("Morgens", "Lauf: 5-km-TEST", test5k(w))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(25, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf", easy(40, w))
        K = (15, 0)
        r["So"] = run("Morgens", "Lauf: Lang", easy(70, w))
    elif w == 25:
        r["Di"] = run("Morgens", "Lauf: Renn-Pace lang", struct(w, 12, [(2, 18, "4 km " + R_, 2, "2 min traben")], 8, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(25, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf + Steigerungen", easy(45, w, strides=6))
        K = (45, 35)
        r["So"] = run("Morgens", "Lauf: Lang locker (nach Generalprobe)", easy(75, w))
    elif w == 26:
        r["Di"] = run("Morgens", "Lauf: Intervalle", struct(w, 15, [(5, 4.4, "1000 m " + I_, 2, "2 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(30, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(50, w, rpart=25))
        K = (30, 25)
        r["So"] = run("Morgens", "Lauf: Lang mit Endbeschleunigung", easy(90, w, rpart=20))
    elif w == 27:
        r["Di"] = run("Morgens", "Lauf: Schwelle", struct(w, 15, [(3, 9, "2 km " + T_, 2.5, "2:30 min traben")], 10, abc=True))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(30, w))
        r["Do"] = run("Morgens", "Lauf: Dauerlauf mit Renn-Pace", easy(45, w, rpart=20))
        K = (30, 20)
        r["So"] = run("Morgens", "Lauf: Lang (letzter langer Lauf)", easy(80, w))
    elif w == 28:
        r["Di"] = run("Morgens", "Lauf: Renn-Pace kurz", struct(w, 10, [(5, 3, "3 min " + R_, 2, "2 min locker")], 10))
        r["Mi"] = run("Morgens", "Lauf: Locker", easy(20, w))
        r["Do"] = run("Morgens", "Lauf: Locker + Steigerungen", easy(30, w, strides=4))
        K = (15, 10)
        r["So"] = run("Morgens", "Lauf: Lang (kurz)", easy(55, w))
    return r, K
