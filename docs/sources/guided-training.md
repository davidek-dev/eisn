# Pacing of the guided training

Code: `lib/features/guided/domain/guided_plan.dart` (EIS-21).

The guided training never changes a dose. Sets, repetitions, holds and named
rests come from the plan (`morning-routine.md`) or the library
(`exercises.md`). To move on by itself it also needs a time for everything
the plan leaves open. These numbers are pacing, not training advice.

| Number | Value | Where it comes from |
| --- | --- | --- |
| One repetition | 3 s | ACSM 2009: moderate velocity, 1-2 s up and 1-2 s down, so 2-4 s. The middle. |
| Cat-cow, one repetition | 6 s | Our choice: one slow breath in and out, as its cues say. |
| Slow calf raise | 5 s | Lowers over 3 s (plan), plus up to 2 s up. |
| Get ready | 10 s | Our choice, no source. |
| Switch sides | 5 s | Our choice, no source. |
| Between sets without a named rest | 10 s | Our choice, no source. |
| Between exercises | 15 s | Our choice, no source: time to change position. |

Source: American College of Sports Medicine (2009), *Progression models in
resistance training for healthy adults*, Med Sci Sports Exerc 41(3):687-708,
<https://pubmed.ncbi.nlm.nih.gov/19204579/>.

A work step left early counts as done from a third of its time on, because
many people do repetitions faster than the pacing. Below that it counts as
skipped.
