"""Setzt plan.tex zusammen."""
from gen import (WEEK_ORDER, render_week, table_run, table_css, table_ftp, table_hr, overview_rows)
from gen_lib import hmm

PREAMBLE = r"""\documentclass[10pt,a4paper]{article}
\usepackage[a4paper,left=1.5cm,right=1.5cm,top=1.7cm,bottom=1.8cm,headsep=0.5cm]{geometry}
\usepackage[T1]{fontenc}
\usepackage[utf8]{inputenc}
\usepackage[ngerman]{babel}
\usepackage[scaled=0.92]{helvet}
\renewcommand\familydefault{\sfdefault}
\usepackage{xcolor,booktabs,tabularx,longtable,multicol,enumitem,amssymb,fancyhdr,array,colortbl}
\usepackage[most]{tcolorbox}
\usepackage[hidelinks]{hyperref}
\usepackage{titlesec}
\usepackage{pifont}

\definecolor{navy}{HTML}{003865}
\definecolor{accent}{HTML}{C8102E}
\definecolor{cSwim}{HTML}{1F6FB2}
\definecolor{cBike}{HTML}{2E7D32}
\definecolor{cRun}{HTML}{D9480F}
\definecolor{cGym}{HTML}{6A4C93}
\definecolor{cRoutine}{HTML}{5C677D}
\definecolor{cInfo}{HTML}{333333}

\titleformat{\section}{\Large\bfseries\color{navy}}{}{0em}{}
\titleformat{\subsection}{\large\bfseries\color{navy}}{}{0em}{}
\titlespacing*{\section}{0pt}{4pt}{6pt}
\setcounter{tocdepth}{2}
\setlength{\parindent}{0pt}
\setlength{\parskip}{3pt}
\setlength{\columnsep}{14pt}
\setlength{\multicolsep}{4pt}

\pagestyle{fancy}
\fancyhf{}
\fancyhead[L]{\small\color{navy}\textbf{PROJEKT SUB 4:30} - Vierlanden-Triathlon L 2027}
\fancyhead[R]{\small\color{navy}David}
\fancyfoot[C]{\small\thepage}
\renewcommand{\headrulewidth}{0.4pt}

\newcommand{\weekhead}[4]{%
\begin{tcolorbox}[colback=navy,colframe=navy,coltext=white,arc=2pt,left=6pt,right=6pt,top=4pt,bottom=4pt,boxsep=0pt]
{\Large\bfseries #1}\hfill{\large\bfseries #2}\\[2pt]
{\small #3}\\[1pt]
{\footnotesize\itshape #4}
\end{tcolorbox}\vspace{-4pt}}

\newtcolorbox{notebox}{colback=accent!5,colframe=accent,arc=2pt,left=4pt,right=4pt,top=2pt,bottom=2pt,boxrule=0.6pt,fontupper=\small}

\newcommand{\dayhead}[2]{\par\vspace{5pt}\noindent\colorbox{navy!12}{\parbox{\dimexpr\linewidth-2\fboxsep\relax}{\textbf{\color{navy}#1}\hfill\textbf{\color{navy}#2}}}\par\vspace{1pt}}

\newcommand{\sess}[5]{\par\vspace{2pt}\noindent\ckbox\hspace{4pt}{\scriptsize\textbf{\textcolor{#1}{#2}}\,\textcolor{gray}{| #3}}\hfill{\small\textbf{#5}}\par\noindent{\small\textbf{#4}}\par}

\newenvironment{stp}{\begin{itemize}[leftmargin=9pt,itemsep=0.5pt,topsep=1pt,parsep=0pt,label={\textbullet}]\small}{\end{itemize}}

\newcounter{fld}
\newcommand{\fldstyle}{bordercolor={0.65 0.65 0.65},backgroundcolor={0.93 0.95 1},charsize=8pt}
\newcommand{\txtfield}[1]{\stepcounter{fld}\TextField[name=t\arabic{fld},width=#1,height=10pt,bordercolor={0.65 0.65 0.65},backgroundcolor={0.93 0.95 1},charsize=8pt]{}}
\newcommand{\ckbox}{\stepcounter{fld}\raisebox{-1pt}{\CheckBox[name=c\arabic{fld},width=9pt,height=9pt,bordercolor={0.3 0.3 0.3},backgroundcolor={1 1 1},checkboxsymbol=\ding{52}]{}}}
\newcommand{\logline}{\par\vspace{2pt}\noindent{\scriptsize\color{gray}Gefühl 1-10: \txtfield{0.8cm}\ \ Schlaf h: \txtfield{0.8cm}\ \ Notiz: \txtfield{\dimexpr\linewidth-5.6cm\relax}}\par}

\newcommand{\freebox}[1]{\par\vspace{2pt}\begin{tcolorbox}[colback=gray!8,colframe=gray!50,arc=2pt,boxrule=0.4pt,left=3pt,right=3pt,top=2pt,bottom=2pt,fontupper=\small]#1\end{tcolorbox}}

\newcommand{\fillbox}[1]{\rule{#1}{0.4pt}}
\renewcommand{\arraystretch}{1.15}
"""

TITLE = r"""
\begin{titlepage}
\centering
\vspace*{2.5cm}
{\fontsize{40}{46}\selectfont\bfseries\color{navy} PROJEKT SUB 4:30\par}
\vspace{0.6cm}
{\LARGE Tagesgenauer Trainingsplan von null bis zur Mitteldistanz\par}
\vspace{1.2cm}
\begin{tcolorbox}[colback=navy!6,colframe=navy,width=0.82\textwidth,arc=3pt]
\centering\large
\textbf{Athlet:} David, M25-29, Hamburg\\[4pt]
\textbf{Rennen:} Vierlanden-Triathlon L, Hamburg, Hohendeicher See\\
2 km Schwimmen | 80 km Rad | 21,1 km Laufen\\[4pt]
\textbf{Renntag:} Sonntag, 20.06.2027 (vorläufig, Termin vom Veranstalter noch nicht bestätigt)\\[4pt]
\textbf{Planlaufzeit:} 04.11.2026 - 20.06.2027\\
4 Wochen Vorbereitung (November) + 29 Wochen Hauptplan
\end{tcolorbox}
\vspace{1cm}
\begin{minipage}{0.82\textwidth}\small
\textbf{So funktioniert dieses Dokument:} Abends den nächsten Tag lesen, morgens machen, Kästchen abhaken. Jede Einheit hat Dauer, Wiederholungen, Pausen und Intensität. Intensitäten stehen als Zonen und Tempo-Kürzel (z.\,B. \emph{E-Pace}, \emph{CSS+8}, \emph{90 \% FTP}). Deine persönlichen Werte dazu stehen auf der \textbf{Werte-Karte} (Seite \pageref{werte}), die du nach jedem Test einmal aktualisierst. Mehr Denken ist nicht nötig.
\end{minipage}
\vfill
{\small Stand: 03.11.2026}
\end{titlepage}
"""


def front_matter(overview):
    return r"""
{\small\setlength{\parskip}{0pt}\tableofcontents}
\clearpage

\section{Spielregeln}
\begin{enumerate}[leftmargin=14pt,itemsep=3pt]
\item \textbf{Jeden Abend den nächsten Tag lesen.} Tasche packen, fertig. Morgens = vor Arbeit/Uni, Abends = danach, Vormittags = Wochenende.
\item \textbf{Freitag ist immer frei.} Die Morgenroutine läuft an allen anderen sechs Tagen. Das ist deine tägliche Gewohnheit.
\item \textbf{Verpasste Einheiten werden nicht nachgeholt.} Der Plan läuft einfach weiter. Einzige Ausnahme: Lange Ausfahrt (Sa) und langer Lauf (So) dürfen getauscht werden. Nie zwei harte Einheiten auf einen Tag ziehen.
\item \textbf{Locker heißt locker.} Rund 80 \% deiner Trainingszeit ist locker (RPE 3-4). Als Sprint-Schwimmer ist dein größtes Risiko, alles zu schnell zu machen. Wer die lockeren Einheiten zu hart läuft, ist in den harten Einheiten zu müde - und verletzt sich.
\item \textbf{Schmerz-Ampel (vor allem Laufen):}
\begin{itemize}[itemsep=0pt]
\item \textbf{Grün:} Schmerz 0-2 von 10, wird beim Laufen nicht schlimmer und ist am nächsten Morgen weg: weitermachen.
\item \textbf{Gelb:} Schmerz 3-4 oder wird während des Laufs schlimmer: Einheit abbrechen, 2 Tage kein Laufen (Rad und Schwimmen sind ok), dann mit halber Dauer wieder einsteigen.
\item \textbf{Rot:} Schmerz ab 5, Hinken, punktueller Knochenschmerz (Schienbein, Mittelfuß): sofort Stopp, Arzt oder Physio.
\end{itemize}
\item \textbf{Krank:} Fieber oder Symptome unterhalb des Halses (Brust, Husten, Gliederschmerzen): kein Training. Nur Schnupfen ohne Fieber: locker, maximal halbe Dauer. Nach Fieber so viele Tage nur locker, wie das Fieber gedauert hat.
\item \textbf{Überlastung erkennen:} Ruhepuls morgens 7+ Schläge über deinem Normalwert, schlechter Schlaf und 3 Tage am Stück keine Lust: 3 Tage nur Morgenroutine + 30 min Spaziergang, dann normal weiter.
\item \textbf{Schlaf:} Ziel 8 Stunden. Schlaf ist das Training, das du nicht siehst.
\item \textbf{Gym-Gewichte:} Es stehen keine kg im Plan, weil die von dir abhängen. Stattdessen \textbf{RIR} (Reps in Reserve): \emph{RIR 2} heißt, nach dem Satz wären noch 2 saubere Wiederholungen möglich gewesen. Gewichte notieren und nach der Regel im Plan steigern.
\item \textbf{Logbuch:} Unter jedem Tag: Häkchen, Gefühl (1-10), Schlaf, Notiz. Sonntagabend die Woche durchsehen.
\item \textbf{Wenn der Renntermin feststeht} und vom 20.06.2027 abweicht: Wochen ab Woche 21 verschieben bzw. Woche 7 oder 11 doppeln (je eine Woche Puffer pro Woche Abweichung).
\end{enumerate}

\clearpage
\section{Der ehrliche Sub-4:30-Check}
\subsection*{So sieht 4:30 h auf 2 km / 80 km / 21,1 km aus}
\begin{tabular}{lllll}
\toprule
\textbf{Disziplin} & \textbf{Zielzeit} & \textbf{Tempo} & \textbf{Dafür nötig im Mai-Test (Woche 24)} \\
\midrule
Schwimmen 2 km & 0:30:00 & 1:30/100 m (mit Neo) & CSS ca. 1:33/100 m oder schneller \\
Wechsel 1 + 2 & 0:04:00 & & Wechsel üben (Generalprobe) \\
Rad 80 km & 2:21:00 & ca. 34 km/h & FTP ca. 265 W (bei ca. 75 kg, Rennrad mit Aufsatzlenker) \\
Laufen 21,1 km & 1:35:00 & 4:30/km & 5 km in ca. 19:50 oder schneller \\
\midrule
\textbf{Gesamt} & \textbf{4:30:00} & & \\
\bottomrule
\end{tabular}

\subsection*{Checkpoints: Bist du auf Kurs?}
\begin{tabular}{lllll}
\toprule
\textbf{Test} & \textbf{CSS / 100 m} & \textbf{FTP} & \textbf{5 km} & \textbf{Dein Ergebnis} \\
\midrule
Woche 8 (Januar) & 1:45 & 200 W & 24:00 & \fillbox{4.5cm} \\
Woche 16 (März) & 1:39 & 235 W & 21:45 & \fillbox{4.5cm} \\
Woche 24 (Mai) & 1:33 & 265 W & 19:50 & \fillbox{4.5cm} \\
\bottomrule
\end{tabular}

\subsection*{Meine Einschätzung, ohne Schönfärben}
Sub 4:30 auf einer Mitteldistanz ist für jemanden, der im November ohne Ausdauerbasis startet, extrem ambitioniert. Die Schwimmzeit ist für dich realistisch. Der Engpass sind Rad und vor allem Laufen: Ein 5-km-Wert unter 20 Minuten und eine FTP um 265 W erreichen die meisten Einsteiger erst nach zwei bis drei Jahren. Mein realistischer Korridor für deine erste Mitteldistanz nach diesem Plan liegt eher bei 5:00 bis 5:45 h, abhängig von Talent, Körpergewicht und davon, wie konsequent du locker trainierst.

Der Plan trainiert trotzdem kompromisslos auf das Ziel hin. Die drei Testwochen zeigen dir objektiv, wo du stehst. \textbf{Am Renntag pacest du nach deinen Testwerten, nicht nach dem Wunschziel} (Seite Rennprognose). Wer auf dem Rad 4:30-Watt fährt ohne 4:30-Form, geht beim Laufen ein und verliert dort mehr Zeit, als er auf dem Rad gewonnen hat.

\clearpage
\section{Intensitäten, Zonen und Kürzel}
\begin{tabularx}{\textwidth}{llXl}
\toprule
\textbf{RPE} & \textbf{Zone} & \textbf{Gefühl} & \textbf{Sprechtest} \\
\midrule
1-2 & Z1 Regeneration & sehr leicht, Ausrollen & mühelos plaudern \\
3-4 & Z2 Grundlage & locker, du könntest stundenlang weitermachen & ganze Sätze \\
5-6 & Z3 Tempo & zügig, konzentriert & kurze Sätze \\
7-8 & Z4 Schwelle & hart, 20-60 min durchhaltbar & einzelne Wörter \\
9-10 & Z5 VO2max / Sprint & sehr hart, wenige Minuten & gar nicht \\
\bottomrule
\end{tabularx}

\subsection*{Kürzel im Plan}
\begin{tabularx}{\textwidth}{lX}
\toprule
\textbf{E-Pace} & Easy, lockeres Lauftempo (Z1-Z2). Der Großteil aller Läufe. \\
\textbf{R-Pace} & Renn-Pace: dein Lauftempo für die 21,1 km nach dem Rad. \\
\textbf{T-Pace} & Threshold/Schwelle (Z4). Ca. das Tempo, das du 60 min durchhalten könntest. \\
\textbf{I-Pace} & Intervall-Tempo (Z5). Ca. dein 3-km-Renntempo. \\
\textbf{CSS} & Critical Swim Speed: dein Schwellentempo im Wasser pro 100 m (aus dem CSS-Test). \\
\textbf{A-Tempo} & Aerobes Schwimmtempo = CSS + 8 s pro 100 m. \\
\textbf{Renntempo} & Schwimmen: CSS + 3 s pro 100 m. \\
\textbf{FTP} & Functional Threshold Power: die Wattleistung, die du ca. 60 min halten kannst (aus dem FTP-Test). \\
\textbf{Renn-Watt} & 75-80 \% FTP. Dein Tempo für die 80 km. \\
\textbf{LTHR} & Laktatschwellen-Puls. Daraus kommen deine Pulszonen (Tabellen). Rad und Laufen haben getrennte Werte. \\
\textbf{Z2 Rad} & 56-75 \% FTP bzw. Puls-Z2 Rad. \\
\textbf{U/min} & Trittfrequenz. Gym-Bikes zeigen sie an. \\
\textbf{RIR} & Reps in Reserve, siehe Spielregeln. \\
\textbf{Koppellauf} & Laufen direkt nach dem Radfahren, Wechsel max. 3 min. \\
\textbf{Steigerung} & 15-20 s locker beschleunigen bis ca. 90 \%, dann austraben. Kein Sprint. \\
\bottomrule
\end{tabularx}

\subsection*{Bis zu den Tests}
November bis Woche 8 steuerst du das Laufen nur nach RPE und Sprechtest, weil dir noch Uhr und Testwerte fehlen. Rad bis Woche 4 nach RPE, danach nach FTP (Gym-Bike mit Wattanzeige). Ohne Wattanzeige gilt immer der Puls. Draußen auf dem Rennrad ohne Powermeter fährst du nach Puls-Zonen Rad: Z2 = Grundlage, Renn-Intensität = 87-92 \% deiner LTHR Rad.

\clearpage
\section{Werte-Karte}\label{werte}
Nach jedem Test eintragen. Die jeweils letzte Zeile gilt. Die Zahlen holst du aus den Tabellen auf den nächsten Seiten.

\subsection*{Schwimmen}
\begin{tabular}{|p{2.3cm}|p{1.4cm}|p{1.4cm}|p{1.5cm}|p{1.5cm}|p{1.6cm}|p{1.6cm}|p{1.6cm}|}
\hline
\textbf{Test} & \textbf{T400} & \textbf{T200} & \textbf{CSS} & \textbf{CSS-5} & \textbf{CSS+3 (Renn)} & \textbf{CSS+8 (A)} & \textbf{CSS+15} \\ \hline
V1 (09.11.26) & & & & & & & \\[8pt] \hline
W8 (18.01.27) & & & & & & & \\[8pt] \hline
W16 (15.03.27) & & & & & & & \\[8pt] \hline
W24 (10.05.27) & & & & & & & \\[8pt] \hline
\end{tabular}

\subsection*{Rad}
\begin{tabular}{|p{2.3cm}|p{1.4cm}|p{1.3cm}|p{1.6cm}|p{1.6cm}|p{1.6cm}|p{1.6cm}|p{1.8cm}|}
\hline
\textbf{Test} & \textbf{Ø-Watt 20 min} & \textbf{FTP} & \textbf{Z2 Watt} & \textbf{SST Watt} & \textbf{95-100 \%} & \textbf{Renn-Watt} & \textbf{LTHR Rad} \\ \hline
W4 (23.12.26) & & & & & & & \\[8pt] \hline
W8 (20.01.27) & & & & & & & \\[8pt] \hline
W16 (17.03.27) & & & & & & & \\[8pt] \hline
W24 (12.05.27) & & & & & & & \\[8pt] \hline
\end{tabular}

\subsection*{Laufen}
\begin{tabular}{|p{2.3cm}|p{1.4cm}|p{1.9cm}|p{1.5cm}|p{1.5cm}|p{1.5cm}|p{1.5cm}|p{1.8cm}|}
\hline
\textbf{Test} & \textbf{5 km} & \textbf{E-Pace} & \textbf{R-Pace} & \textbf{T-Pace} & \textbf{I-Pace} & \textbf{LTHR Lauf} & \textbf{Puls Z2 Lauf} \\ \hline
W8 (19.01.27) & & & & & & & \\[8pt] \hline
W16 (16.03.27) & & & & & & & \\[8pt] \hline
W24 (11.05.27) & & & & & & & \\[8pt] \hline
\end{tabular}

\subsection*{Pulszonen in der Pixel Watch}
Nach Woche 8 die Zonen aus den Pulstabellen manuell in der Fitbit-/Pixel-App hinterlegen (Lauf-Werte). Handgelenk-Puls reagiert verzögert: Bei kurzen Intervallen gilt die Pace, nicht der Puls.

\clearpage
\section{Nachschlagetabellen}
\subsection*{Lauf-Tempo aus deinem 5-km-Test (min:s pro km)}
{\small Zeile mit deiner 5-km-Zeit suchen (aufrunden). R-Pace ist rund 5 \% langsamer als dein offenes Halbmarathon-Potenzial, weil du vorher 80 km Rad fährst. Tri-HM = erwartete Laufzeit im Rennen.}

{\footnotesize
\begin{longtable}{lrcccccccc}
\toprule
\textbf{5 km} & \textbf{VDOT} & \textbf{E-Pace} & \textbf{R-Pace} & \textbf{T-Pace} & \textbf{I-Pace} & \textbf{400 m @I} & \textbf{800 m @I} & \textbf{1000 m @I} & \textbf{Tri-HM} \\
\midrule
""" + table_run() + r"""
\bottomrule
\end{longtable}}

\clearpage
\subsection*{Schwimm-Tempo aus deinem CSS (min:s pro 100 m)}
{\footnotesize
\begin{tabular}{lcccccccc}
\toprule
\textbf{CSS} & \textbf{CSS-5} & \textbf{CSS-2} & \textbf{CSS+2} & \textbf{CSS+3 Renn} & \textbf{CSS+5} & \textbf{CSS+8 (A)} & \textbf{CSS+15 locker} & \textbf{2 km Renntempo} \\
\midrule
""" + table_css() + r"""
\bottomrule
\end{tabular}}

\vspace{6pt}
{\small Mit Neo schwimmst du ca. 3-5 s/100 m schneller, durch Orientierung und Gedränge im See verlierst du ungefähr dasselbe wieder. Die 2-km-Spalte ist deshalb eine brauchbare Rennprognose.}

\subsection*{Rad-Watt aus deiner FTP}
{\footnotesize
\begin{tabular}{rcccccccc}
\toprule
\textbf{FTP} & \textbf{Z2 56-75 \%} & \textbf{Z3 76-87 \%} & \textbf{SST 88-93 \%} & \textbf{95-100 \%} & \textbf{110-115 \%} & \textbf{Renn 75-80 \%} & \textbf{km/h*} & \textbf{80 km*} \\
\midrule
""" + table_ftp() + r"""
\bottomrule
\end{tabular}}

{\scriptsize *bei 78 \% FTP, flach, windstill, Fahrer + Rad ca. 85 kg, Rennrad mit Aufsatzlenker in guter Position. Die Vierlande sind flach, aber oft windig: rechne 1-2 km/h ab.}

\clearpage
\subsection*{Pulszonen Laufen (aus LTHR Lauf = Ø-Puls 5-km-Test)}
{\footnotesize
\begin{tabular}{rccccc}
\toprule
\textbf{LTHR} & \textbf{Z1 (unter 85 \%)} & \textbf{Z2 (85-89 \%)} & \textbf{Z3 (90-94 \%)} & \textbf{Z4 (95-99 \%)} & \textbf{Z5 (ab 100 \%)} \\
\midrule
""" + table_hr(155, 200, (0.85, 0.90, 0.95, 1.00)) + r"""
\bottomrule
\end{tabular}}

\subsection*{Pulszonen Rad (aus LTHR Rad = Ø-Puls 20-min-Test x 0,95)}
{\footnotesize
\begin{tabular}{rccccc}
\toprule
\textbf{LTHR} & \textbf{Z1 (unter 81 \%)} & \textbf{Z2 (81-89 \%)} & \textbf{Z3 (90-93 \%)} & \textbf{Z4 (94-99 \%)} & \textbf{Z5 (ab 100 \%)} \\
\midrule
""" + table_hr(145, 190, (0.81, 0.90, 0.94, 1.00)) + r"""
\bottomrule
\end{tabular}}

\clearpage
\section{Übungslexikon}
\subsection*{Morgenroutine}
\begin{tabularx}{\textwidth}{>{\bfseries}p{3.6cm}X}
Katze-Kuh & Vierfüßlerstand. Einatmen: Bauch sinkt, Blick nach vorn. Ausatmen: Rücken rund, Kinn zur Brust. \\
World's Greatest Stretch & Ausfallschritt, gleiche Hand wie vorderes Bein neben den Fuß, Ellbogen Richtung Knöchel, dann Arm zur Decke aufdrehen. \\
Glute Bridge & Rückenlage, Füße hüftbreit. Becken hoch, bis Knie-Hüfte-Schulter eine Linie sind, Po anspannen. Einbeinig: anderes Bein gestreckt in der Luft. \\
Unterarmstütz (Plank) & Ellbogen unter Schultern, Körper gerade wie ein Brett, Po nicht hoch, Bauchnabel zur Wirbelsäule. Ruhig atmen. \\
Seitstütz & Ellbogen unter Schulter, Hüfte hoch, Körper in einer Linie. Auf Knien: Knie gebeugt als Auflage. Mit Hüftsenkungen: Hüfte kontrolliert absenken und wieder hoch. \\
Dead Bug & Rückenlage, Arme zur Decke, Knie 90 Grad über der Hüfte. Gegengleich Arm und Bein strecken, Lendenwirbel bleibt am Boden. \\
Wadenheben an Stufe & Ballen auf der Treppenkante, Fersen tief absenken, hoch auf die Zehen. Einbeinig: an Geländer festhalten. \\
Einbeinstand & Barfuß, leicht gebeugtes Knie. Steigerung: auf Kissen, dann Augen zu. \\
Copenhagen Plank kurz & Seitstütz, oberes Knie liegt auf einer Bank/Sofa, unteres Bein in der Luft. Kräftigt die Adduktoren. \\
Plank mit Schulter-Taps & Liegestützposition, abwechselnd Hand zur gegenüberliegenden Schulter, Hüfte bleibt ruhig. \\
\end{tabularx}

\subsection*{Kraft}
\begin{tabularx}{\textwidth}{>{\bfseries}p{3.6cm}X}
Goblet Squat & Kurzhantel senkrecht vor der Brust, tief in die Hocke, Knie über den Zehen, Rücken gerade. \\
Kniebeuge Langhantel & Stange auf dem oberen Rücken, schulterbreit, bis Oberschenkel mindestens parallel. Erst Technik, dann Gewicht. Im Rack mit Sicherungsablagen. \\
Rumänisches Kreuzheben & Gewicht an den Oberschenkeln entlang nach unten schieben, Hüfte nach hinten, Knie leicht gebeugt, Rücken neutral, bis Dehnung hinten im Oberschenkel. \\
Bulgarian Split Squat & Hinterer Fuß auf Bank, vorderes Bein trägt. Senkrecht nach unten, bis hinteres Knie fast den Boden berührt. \\
Hip Thrust & Oberer Rücken an Bank, Stange (gepolstert) auf der Hüfte, Hüfte hochdrücken bis zur Linie, oben 1 s Po anspannen. \\
Step-up & Ganzer Fuß auf Kasten, nur mit dem oberen Bein hochdrücken, unten nicht abstoßen. \\
Box Jumps & Beidbeinig auf Kasten springen, weich landen, \textbf{heruntersteigen}, nicht springen. \\
Pogo-Sprünge & Kleine schnelle Sprünge nur aus dem Fußgelenk, Bodenkontakt so kurz wie möglich. \\
Pallof Press & Seitlich zum Kabelzug, Griff vor der Brust, Arme gerade nach vorn drücken, Rumpf darf nicht zur Seite drehen. \\
Holzhacker / Woodchop & Kabel diagonal von hoch nach tief (oder umgekehrt) ziehen, Kraft aus der Rumpfrotation. \\
Face Pulls & Seil auf Augenhöhe zum Gesicht ziehen, Ellbogen hoch und weit, Schulterblätter zusammen. Wichtig für gesunde Schwimmerschultern. \\
Straight-Arm-Pulldown & Am hohen Kabel, Arme fast gestreckt, Stange in einem Bogen bis zu den Oberschenkeln ziehen. Wie der Unterwasserzug beim Kraulen. \\
Farmer's Walk / Suitcase Carry & Schwere Kurzhanteln (beide Hände) bzw. eine Hantel (eine Seite) tragen, aufrecht, ohne zur Seite zu kippen. \\
Bird Dog & Vierfüßlerstand, gegengleich Arm und Bein strecken, 3 s halten, Becken bleibt gerade. \\
Seitliches Gehen mit Miniband & Band über den Knien, leicht in die Knie, kleine Schritte seitlich, Spannung im Band halten. \\
\end{tabularx}

\subsection*{Schwimm-Drills}
\begin{tabularx}{\textwidth}{>{\bfseries}p{3.6cm}X}
Abschlagschwimmen & Ein Arm wartet vorne, bis der andere ihn \glqq abschlägt\grqq. Lange Gleitphase, ruhiger Zug. \\
Faustschwimmen & Mit geschlossener Faust kraulen. Du lernst, mit dem ganzen Unterarm zu ziehen. \\
Einarmig & Ein Arm vorne gestreckt, der andere zieht. Atmen zur Seite des ziehenden Arms. \\
6-1-6 & 6 Beinschläge in Seitlage, 1 Zug, 6 Beinschläge auf der anderen Seite. Rotation und Wasserlage. \\
Reißverschluss & Beim Rückholen den Daumen an der Körperseite entlang hochziehen. Hoher Ellbogen. \\
Scullen vorne & Arme vorne gestreckt, Hände machen kleine Achten. Gefühl für den Wasserfassen. \\
Wasserball-Kraul & Kopf über Wasser, Blick nach vorn. Trainiert das Orientieren (Sighting) im See. \\
Sighting & Alle 6-9 Züge kurz die Augen über die Wasserlinie (Krokodilaugen), dann zur Seite atmen. \\
\end{tabularx}

\subsection*{Lauf-ABC (8 min, vor harten Läufen)}
Je 2 x 20 m, zurück gehen: \textbf{Fußgelenksarbeit} (schnelle kleine Schritte über den Ballen), \textbf{Skippings} (Kniehebelauf, kurz und schnell), \textbf{Anfersen}, \textbf{Hopserlauf} (rhythmisch, Arm gegen Bein). Dann 2 Steigerungen über 80 m.

\clearpage
\section{Ausrüstung und Termine}
\begin{tabularx}{\textwidth}{lX}
\toprule
\textbf{Wann} & \textbf{Was} \\
\midrule
Sofort (Nov.) & Laufschuhe mit Laufanalyse, Laufkleidung für Kälte, Stirnlampe, Reflexweste, Schwimmbrille (klar), Badehose, Gym-Mitgliedschaft. Pullbuoy, Paddles und Brett gibt es meist im Bad, sonst ca. 30 Euro. \\
Januar & Pixel Watch: alle Läufe und Radeinheiten aufzeichnen. \\
Februar & Rennrad mit Bikefitting, Aufsatzlenker (Clip-on), Klickpedale + Radschuhe, Helm, Licht, Flaschenhalter x 2, Satteltasche mit Schlauch/Reifenhebern/Minipumpe. Optional und sehr hilfreich: Rollentrainer für Regentage. \\
März & Zweites Paar Laufschuhe (abwechselnd laufen schont die Beine). \\
April & Neoprenanzug (kaufen oder Saisonmiete), Trisuit, Startnummernband, elastische Schnürsenkel, verspiegelte Schwimmbrille für den See. \\
Anmeldung & Vierlanden-Triathlon L: sobald die Anmeldung öffnet. 2026 war die Veranstaltung ausgebucht. \\
Mai & Rennverpflegung festlegen (Gels, Iso) und in jeder langen Einheit testen. \\
Juni (W28) & Rad-Service. \\
\bottomrule
\end{tabularx}

\section{Ernährung - das Nötigste}
\begin{itemize}[itemsep=1pt]
\item \textbf{Alltag:} 3 Mahlzeiten mit Eiweiß (ca. 1,6 g pro kg Körpergewicht und Tag), viel Gemüse, Kohlenhydrate an die Trainingslast anpassen: an langen Tagen mehr Reis, Nudeln, Kartoffeln, Brot.
\item \textbf{Vor dem Morgentraining:} Bis 60 min locker geht nüchtern oder mit einer Banane. Vor harten Einheiten: Banane oder Toast mit Honig 30-60 min vorher.
\item \textbf{Während:} Unter 60 min nur Wasser. Ab 60 min 30-60 g Kohlenhydrate pro Stunde. Ab Woche 13 in langen Einheiten 60-80 g pro Stunde (Magen trainieren).
\item \textbf{Danach:} Innerhalb von 60 min Mahlzeit mit Kohlenhydraten und 20-30 g Eiweiß.
\item \textbf{Renn-Verpflegung:} Rad 60-90 g Kohlenhydrate und 500-750 ml pro Stunde, Laufen alle 20-25 min ein Gel mit Wasser. Nur das, was du vorher getestet hast.
\end{itemize}

\clearpage
\section{Phasenübersicht}
{\footnotesize E = Entlastungswoche. Zeiten in h:mm, gerundet.}

{\footnotesize
\begin{longtable}{llllrrrrrl}
\toprule
\textbf{Woche} & \textbf{Montag} & \textbf{Phase} & & \textbf{Gesamt} & \textbf{Schw.} & \textbf{Rad} & \textbf{Lauf} & \textbf{Kraft} & \textbf{Test} \\
\midrule
""" + overview + r"""
\bottomrule
\end{longtable}}
"""


BACK = r"""
\clearpage
\section{Rennprognose (nach Woche 24 ausfüllen)}
Diese Seite entscheidet dein Rennziel und dein Pacing. Werte aus der Werte-Karte (Woche 24) und den Tabellen.

\begin{tabular}{|p{4.2cm}|p{5.2cm}|p{3.2cm}|p{3.2cm}|}
\hline
\textbf{Disziplin} & \textbf{Woher} & \textbf{Prognose} & \textbf{Renn-Vorgabe} \\ \hline
Schwimmen 2 km & CSS-Tabelle, Spalte 2 km Renntempo & & CSS+3 /100 m \\[10pt] \hline
Wechsel 1 + 2 & Pauschal & 0:05:00 & \\[10pt] \hline
Rad 80 km & FTP-Tabelle, Spalte 80 km (bei Wind +5 min) & & Renn-Watt: \\[10pt] \hline
Laufen 21,1 km & Lauf-Tabelle, Spalte Tri-HM & & R-Pace: \\[10pt] \hline
\textbf{Gesamt} & & & \\[10pt] \hline
\end{tabular}

\vspace{8pt}
\textbf{Wenn die Summe über 4:30 liegt:} Dann ist die Summe dein Rennziel. Nicht die Watt oder die Pace erhöhen, um auf 4:30 zu kommen. Ein gleichmäßig gepacetes Rennen ist fast immer schneller als ein zu schnell angegangenes.

\section{Renntag}
\subsection*{Ablauf}
\begin{tabularx}{\textwidth}{lX}
\toprule
Start -3:00 h & Aufstehen. Frühstück: ca. 2 g Kohlenhydrate pro kg (z.\,B. Weißbrot mit Honig/Marmelade, Banane), 500 ml trinken. Kein Experiment. \\
Start -2:00 h & Ankunft Wechselzone, Rad einchecken, Reifendruck prüfen, Gang leicht einlegen, Flaschen und Riegel ans Rad. Laufschuhe mit elastischen Senkeln bereitlegen. \\
Start -45 min & 10 min sehr locker laufen mit 3 Steigerungen, Mobility. \\
Start -30 min & Neo an, ein Gel mit Wasser. \\
Start -15 min & 5-10 min einschwimmen mit 3 x 20 Zügen zügig, Orientierungspunkte für die Bojen merken. \\
\bottomrule
\end{tabularx}

\subsection*{Pacing}
\begin{itemize}[itemsep=2pt]
\item \textbf{Schwimmen:} Du bist schnell. Genau deshalb: erste 200 m nur zügig, nicht sprinten. Danach Renntempo (CSS+3), Sighting alle 6-8 Züge. Ziel ist, aus dem Wasser zu kommen und dich frisch zu fühlen.
\item \textbf{Rad:} Erste 15 min unter Renn-Watt bzw. Puls Z2 Rad. Danach Renn-Watt bzw. 87-92 \% LTHR Rad. Gegen den Wind nicht über 85 \% FTP drücken. Alle 15-20 min essen/trinken: 60-90 g Kohlenhydrate pro Stunde. Letzte 5 km lockerer, Füße aus den Schuhen nur, wenn geübt.
\item \textbf{Laufen:} Erste 3 km bewusst 10 s/km langsamer als R-Pace, dann R-Pace. Ab km 15 darfst du zulegen, wenn noch etwas da ist. Jede Verpflegungsstelle: Wasser, alle 20-25 min ein Gel.
\end{itemize}

\subsection*{Packliste}
\begin{multicols}{3}\small
\textbf{Schwimmen}\\
$\square$ Neo + Gleitmittel\\
$\square$ 2 Schwimmbrillen\\
$\square$ Badekappe (Veranstalter)\\
$\square$ Trisuit\\
$\square$ Uhr

\textbf{Rad}\\
$\square$ Rad, Reifen geprüft\\
$\square$ Helm, Radbrille\\
$\square$ Radschuhe\\
$\square$ 2 Flaschen gefüllt\\
$\square$ Riegel/Gels\\
$\square$ Ersatzschlauch, Pumpe\\
$\square$ Startnummer am Rad/Helm

\textbf{Laufen + Sonstiges}\\
$\square$ Laufschuhe, Senkel\\
$\square$ Startnummernband\\
$\square$ Kappe, Sonnencreme\\
$\square$ Gels (4-5 Stück)\\
$\square$ Frühstück, Wasser\\
$\square$ Wechselkleidung\\
$\square$ Ausweis, Startunterlagen
\end{multicols}

\vspace{6pt}
\begin{tcolorbox}[colback=navy,colframe=navy,coltext=white,arc=3pt]
\centering\large\bfseries Sieben Monate, jeden Morgen. Am 20.06. holst du dir nur noch ab, was du dir erarbeitet hast.
\end{tcolorbox}
"""


def main():
    weeks_tex, weekdata = [], []
    for w in WEEK_ORDER:
        tex, total, agg = render_week(w)
        weeks_tex.append(tex)
        weekdata.append((w, total, agg))
    doc = PREAMBLE + r"\begin{document}\begin{Form}" + TITLE + front_matter(overview_rows(weekdata))
    doc += "\n\\clearpage\n\\section{Wochenpläne}\nJede Woche beginnt auf einer neuen Seite. Die Hinweis-Box oben enthält, was du diese Woche zusätzlich erledigen musst.\n"
    doc += "\n".join(weeks_tex)
    doc += BACK + r"\end{Form}\end{document}"
    with open("plan.tex", "w") as f:
        f.write(doc)
    for w, total, agg in weekdata:
        print(f"{w:>3} {hmm(total):>6}  swim {hmm(agg['swim'])} bike {hmm(agg['bike'])} run {hmm(agg['run'])} gym {hmm(agg['gym'])} rout {hmm(agg['routine'])}")


if __name__ == "__main__":
    main()
