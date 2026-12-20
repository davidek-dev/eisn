# Pain traffic light

Status: researched 2026-12-19 (EIS-39).

## The rule in this repo

From `tool/reference/plan_generator/mk.py` (see also the reference
README) and listed as a safety limit in `.claude/rules/domain.md`:

- 0-2 of 10 and not getting worse: continue.
- 3-4 or getting worse: stop, next day walk only (30 min).
- 5 or more, limping, or point pain on a bone (shin, foot): pause and see
  a doctor.

Not yet implemented in Dart.

## What the sources say

1. **Silbernagel KG, Thomeé R, Eriksson BI, Karlsson J.** "Continued
   sports activity, using a pain-monitoring model, during rehabilitation
   in patients with Achilles tendinopathy: a randomized controlled study."
   *Am J Sports Med* 35(6):897-906, 2007.
   doi:[10.1177/0363546506298279](https://doi.org/10.1177/0363546506298279)
   - RCT, 38 patients. Continuing running and jumping under a
     pain-monitoring model had no negative effect compared with active
     rest. The abstract does not state the thresholds.
2. **Habets B, van Cingel REH, Backx FJG, et al.** "No Difference in
   Clinical Effects When Comparing Alfredson Eccentric and Silbernagel
   Combined Concentric-Eccentric Loading in Achilles Tendinopathy: A
   Randomized Controlled Trial." *Orthop J Sports Med*, 2021.
   doi:[10.1177/23259671211031254](https://doi.org/10.1177/23259671211031254)
   (read on [PMC8554573](https://pmc.ncbi.nlm.nih.gov/articles/PMC8554573))
   - Describes the Silbernagel model as: pain during activity "should not
     exceed 5 on a 0 to 10 numerical rating scale", and symptoms "should
     have subsided within 24 hours".
3. A 2026 trial protocol (Moreno et al., *PLoS One* 21(3):e0342934,
   doi:[10.1371/journal.pone.0342934](https://doi.org/10.1371/journal.pone.0342934))
   cites Silbernagel & Crossley 2015 (*J Orthop Sports Phys Ther*
   45(11):876-886) and uses "more than 4/10 during or in the day after the
   run" as the limit. I could not read Silbernagel & Crossley 2015 itself.

No source was found for the "point pain on a bone means see a doctor"
rule. It matches common advice on bone stress injuries, but I did not read
a source I can cite.

## Assessment

- The published model is for patients with Achilles tendinopathy, not for
  healthy runners. It allows **more** pain (up to 5/10, or 4/10 in the
  2026 protocol) than the reference, as long as it settles within 24 h
  and does not get worse.
- The reference is **stricter**: it stops at 3/10. That is a conservative
  choice for a restart plan, not a contradiction of safety guidance.
- The reference has no 24 h / next-morning check, which the published
  model uses. See OD-8.

## Agreement with code

| Item | Code | Agrees? |
| --- | --- | --- |
| Continue at 0-2 | `mk.py` text | stricter than published (≤ 5) |
| Stop at 3-4 | `mk.py` text | stricter than published |
| Doctor at 5+ / limping / bone pain | `mk.py` text | 5+ matches the upper limit; bone rule unsourced |
| 24 h response check | missing | differs, OD-8 |
