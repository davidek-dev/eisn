import sys, datetime as dt
sys.path.insert(0,'/home/claude/plan')
from build import PREAMBLE
from gen_lib import esc

def fm(s):
    return f"{s//60}:{s%60:02d} min" if s%60 else f"{s//60} min"

H=[(6,60,120),(8,60,120),(8,90,120),(8,90,90),(6,120,120),(7,120,120)]
L=[(5,60,120),(5,60,120),(6,60,120),(6,60,120),(5,90,120),(6,90,120)]
plan=[]
d=dt.date(2026,11,18); hi=li=0; toggle=True
while d<=dt.date(2026,12,1):
    if d.weekday()==4:
        plan.append((d,None)); d+=dt.timedelta(1); continue
    if toggle: r=H[hi]; hi+=1; kind="Hauptlauf"
    else: r=L[li]; li+=1; kind="Leichter Lauf"
    toggle=not toggle
    plan.append((d,(kind,r))); d+=dt.timedelta(1)

DN=["Montag","Dienstag","Mittwoch","Donnerstag","Freitag","Samstag","Sonntag"]
out=[PREAMBLE, r"\begin{document}\begin{Form}"]
out.append(r"""\begin{tcolorbox}[colback=navy,colframe=navy,coltext=white,arc=2pt]
{\Large\bfseries Laufplan 18.11. - 01.12.2026}\hfill{\large\bfseries Neustart}\\[2pt]
{\small Jeden Tag außer Freitag. Abwechselnd Hauptlauf und leichter Lauf. Laufen immer sehr locker, gehen zügig.}
\end{tcolorbox}
\begin{notebox}\begin{stp}
\item \textbf{Tempo:} Laufen so langsam, dass du in ganzen Sätzen sprechen kannst (RPE 3-4). Zu schnell ist der häufigste Fehler.
\item \textbf{Technik:} kurze Schritte, leise aufsetzen, aufrecht. Wenn möglich auf weichem Untergrund (Park, Waldweg, Tartanbahn).
\item \textbf{Jeden Tag laufen:} Die leichten Tage sind absichtlich kurz, damit Sehnen und Knochen zwischen den Hauptläufen mitkommen. Nicht verlängern.
\item \textbf{Schmerz-Ampel:} 0-2 von 10 und nicht schlimmer werdend: weiter. 3-4 oder schlimmer werdend: abbrechen, nächsten Tag nur 30 min gehen. Ab 5, Hinken oder punktueller Knochenschmerz (Schienbein, Fuß): Pause und zum Arzt.
\item \textbf{Gym:} am besten an den Tagen mit leichtem Lauf, abends.
\end{stp}\end{notebox}
\begin{multicols}{2}""")
for d,x in plan:
    out.append(r"\par\noindent\begin{minipage}{\linewidth}\dayhead{%s}{%s}"%(DN[d.weekday()],d.strftime("%d.%m.")))
    if x is None:
        out.append(r"\freebox{FREI. Kein Lauf. Spazieren ist ok.}\end{minipage}\par"); continue
    kind,(n,a,b)=x
    tot=5+n*(a+b)//60+5
    steps=["5 min zügig gehen",
           f"**{n} x ({fm(a)} laufen / {fm(b)} gehen)**, Laufen sehr locker (RPE 3-4)",
           "5 min gehen"]
    if kind=="Leichter Lauf":
        steps.append("Danach Laufkräftigung (5 min): Wadenheben an Stufe 2 x 15, Glute Bridge 2 x 12, Einbeinstand 2 x 30 s je Bein")
        tot+=5
    else:
        steps.append("Danach 5 min dehnen: Waden an der Wand 2 x 30 s, Hüftbeuger kniend 2 x 30 s je Seite")
        tot+=5
    out.append(r"\sess{cRun}{LAUFEN}{%s}{%s}{%d min}"%("Morgens oder Abends",kind,tot))
    out.append(r"\begin{stp}"+"".join(r"\item "+esc(s) for s in steps)+r"\end{stp}\logline\end{minipage}\par")
out.append(r"""\end{multicols}
\begin{notebox}\textbf{Am 01.12. abends:} Schick mir kurz, wie es lief: geschaffte Tage, Gefühl 1-10, Schmerzen ja/nein. Dann bekommst du den Plan für Dezember.\end{notebox}
\end{Form}\end{document}""")
t="\n".join(out).replace(r"\usepackage[ngerman]{babel}","").replace(r"\textbf{PROJEKT SUB 4:30} - Vierlanden-Triathlon L 2027",r"\textbf{LAUFPLAN} - Neustart November 2026")
open("Laufplan_18-11_bis_01-12.tex","w").write(t)
