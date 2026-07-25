# Position: construction noise permits should be time-bounded and publicly queryable

**This document is advocacy, not analysis.** Everything else in this repo is a
technical design that stands or falls on its own merits. This is the author's
opinion about policy, stated openly so that a reader can weigh it, disagree with
it, or ignore it — and so that nobody has to guess at the motivation behind the
project. If you are here for the API design, you can skip this file entirely and
lose nothing.

*— Daniel Rosehill, Jerusalem, 25 July 2026*

## The experience this comes from

Jerusalem is being built at an extraordinary pace. That is not, in itself, a
complaint: a growing city has to build, and housing has to come from somewhere.
The complaint is narrower, and it is about **information**, not construction.

If a large residential project begins next to your building, here is what you
can typically find out:

- **How long it will last:** nothing reliable. Site management may offer an
  estimate. That estimate may be optimistic, may be revised, and is not binding.
- **What hours it may work:** the national regulations exist, and a Jerusalem
  municipal by-law adds to them, but neither is presented anywhere a resident
  will encounter, and neither is site-specific.
- **Whether *this* site has a permit for noise-generating work, and until
  when:** nothing. There is no register you can query.
- **Whether that permit has been extended:** nothing.
- **What to do when work starts before 07:00 or continues past 19:00:** call
  someone, and hope.

You can, in other words, wake up one morning to rock drilling twenty metres from
your bedroom and have no way of learning when it will stop. That asymmetry is
the thing this project objects to. Not the noise — the fact that the noise is
open-ended in a way that only appears open-ended from one side of the wall.

## The position

Four claims, in order of how strongly they're held.

### 1. Noise-generating construction should require a time-bounded permit

Work that will predictably impose serious noise on residents — excavation, rock
drilling, breaking, cutting, piling — should proceed under a permit with an
**explicit expiry date**, distinct from the building permit itself. Not
"expected duration". An expiry.

Israel already has the pieces: an equipment emission standard (1979), noise
level limits (1990), rules on permitted operating times (1992), and a municipal
by-law. What is missing is a **site-specific, dated, enforceable instrument**
attached to a particular address for a particular window.

### 2. That permit's essential terms should be public and machine-readable

At minimum: the site and its boundary, the class of activity permitted, the
permitted hours, the valid-from and valid-until dates, every extension with its
date and stated reason, and the channel for complaints.

Public in a real sense — a queryable register, not a document obtainable by
filing a request and waiting. The shape it would take is specified in
[api.md](api.md#proposed-permit-endpoints), and specifying it is deliberate: it
is much harder to argue that publication is impractical once someone has written
down the twelve fields it would take.

None of these fields are commercially sensitive. They describe a permission
granted by a public authority to impose a burden on the public.

### 3. Exceeding the permit should carry a meaningful financial penalty

A permit whose breach costs less than compliance is a schedule, not a
constraint. If work outside permitted hours saves more than the fine, it will
happen — which is a statement about incentives, not about the character of
anyone in construction.

**This is the weakest of the four claims,** and it is the one held with the
least confidence. Penalty design is genuinely hard, over-penalising delays
housing that people need, and the author has no expertise in it. It is included
because leaving it out would be dishonest about what the position implies, not
because it is a considered proposal.

### 4. Residents should be notified before work begins

Not a legal notice buried in a filing. A plain-language notification to the
affected radius before the noisy phase starts, stating what will happen, during
which hours, and until when.

## Why this project rather than a letter to the municipality

Because the argument for disclosure is much stronger with a measurement behind
it.

"It's very loud" is an opinion, and it is met — reasonably — with the observation
that construction is loud, that everyone finds their own situation exceptional,
and that the city has to be built. That exchange goes nowhere, and both sides
are partly right.

"LAeq exceeded 70 dB(A) for six hours on 23 of the last 30 days, with a
background floor never falling below 52 dB(A), and work began before 07:00 on
nine occasions" is a different kind of statement. It can be checked. It can be
wrong. It can be argued with on the merits. That is the entire point of building
the station.

And the measurement makes the transparency gap concrete in a way that argument
alone does not: **once you have a station producing out-of-hours events, the
absence of a permit register stops being an abstract governance criticism and
becomes an operational problem.** You have detected that work occurred at 03:12.
You cannot determine whether it was permitted, because that information is not
published anywhere. The missing dataset is now a hole in a working system rather
than a complaint about principle.

## What this project is *not* claiming

Stated explicitly, because advocacy documents drift:

- **Not** that construction should be prevented, slowed, or made more expensive.
  Jerusalem needs housing.
- **Not** that any specific contractor, developer or site is acting unlawfully.
  This repo contains no allegation about any named party, and the API is
  deliberately designed to describe places rather than actors — see the
  non-goals in [concept.md](concept.md).
- **Not** that citizen sensor data should be legally binding. It shouldn't. A
  $3 MEMS microphone is not a Class 1 instrument and this repo says so
  repeatedly and at length. Citizen data's proper role is to establish that a
  formal measurement is warranted.
- **Not** that municipal officials are indifferent. The 2024 State Comptroller
  report found local authorities handling noise complaints with, in some cases,
  **no accredited inspectors at all** — a capacity problem, not an attitude
  problem. Published permits and volunteer measurement would both *reduce* the
  enforcement burden, by letting residents self-serve the questions that
  currently require a phone call.
- **Not** that this is a uniquely Israeli failing. Plenty of jurisdictions
  publish construction permits and their conditions; plenty of others don't.
  Israel happens to be where the author lives, and Jerusalem is where the
  drilling is.

## The counterarguments, taken seriously

**"Publishing permits invites vexatious complaints."** Possibly. It also lets
residents check *before* complaining that the work is in fact permitted, which
should reduce baseless complaints at least as much as it enables informed ones.
The current state — where nobody can check anything — maximises uncertainty on
both sides.

**"Schedules genuinely change; a hard end date is unrealistic."** Which is why
the schema has an explicit `extensions[]` array with dates and reasons.
Extension is normal. Extension *without a record* is the problem. A site that
has been extended four times is telling residents something true and useful.

**"This is a lot of administrative overhead."** It is twelve fields on a permit
that is already being issued. The overhead is in publishing a register, and
that is a solved problem in every jurisdiction that has one.

**"Citizen sensors will produce bad data and bad-faith arguments."** Some will.
This is exactly why the design puts so much weight on
[`/about`](api.md#get-stationsidabout), on `stated_uncertainty_db`, on the
mandatory `limitations[]` array, and on publishing the detection `rule` inside
every event. Data whose provenance is fully exposed is much harder to misuse
than data presented as a bare number — and much easier to rebut when it *is*
misused.

**"You are the person being kept awake; you are not a neutral party."** Correct.
That's why this file exists.

## What would change the author's mind

- Evidence that a public permit register measurably increases vexatious
  complaints or delays housing delivery, in a comparable jurisdiction.
- A workable reason why `valid_until` specifically cannot be published — one
  that isn't about administrative convenience.
- Evidence that residents don't in fact want this. It's assumed here that people
  living beside a construction site want to know when it ends. That's an
  assumption, not a finding.

## Relationship to the rest of this repo

The technical work does not depend on any of the above. The API design would be
the same if the motivation were purely academic; the endpoints, the data model
and the provenance requirements all stand on their own.

The one place the position surfaces in the design is the
[proposed permit endpoints](api.md#proposed-permit-endpoints), which are marked
throughout as **not implementable today, because the data does not exist**. They
are in the spec as an argument, and they should be read as one.
