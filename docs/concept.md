# Concept

## The one-paragraph version

A volunteer puts a small, weatherproof, mains-powered sensor on their balcony.
It measures A-weighted sound level continuously, particulate matter every few
minutes, and structural vibration at high rate. The readings go two places at
once: into the volunteer's own Home Assistant (private, immediate, theirs), and
into a small container on their own server whose only job is to validate,
aggregate and periodically publish to a public API at `noisycity.org`. The
public API serves raw readings, server-computed aggregates, cross-parameter
correlations, and a rich provenance record for every station — so that a number
in dB(A) arrives with enough context to be believed.

## The problem, stated plainly

Two problems, and they compound.

**1. There is no easy way to contribute urban noise data.** Weather has a dozen
volunteer networks. Air quality has Sensor.Community and OpenAQ. Noise — the
environmental nuisance that Israelis rank first, and that the WHO treats as the
second-largest environmental burden of disease in Europe after air pollution —
has academic pilots and abandoned apps. If you build a good noise station today
there is no obvious, living place to send its data. See
[landscape.md](landscape.md).

**2. Construction noise is unmeasured, and its duration is unknowable.** In
Jerusalem right now, the pace of residential construction means large numbers of
people live beside active sites for months or years. The regulatory framework
exists — the Abatement of Nuisances Regulations (Unreasonable Noise), 1990, a
1992 companion on permitted operating times, a 1979 equipment emission standard,
plus a Jerusalem municipal by-law — but from a resident's side of the wall,
almost none of it is legible. You cannot look up whether the site next door has
a permit, what it permits, or when it expires. And nobody is measuring, so any
complaint reduces to one person's word against another's.

A single well-documented station does not fix either problem. It does two
smaller things that are worth doing anyway: it produces an actual record of what
one location experienced, and it forces the design question — *what would the
data interface look like if this were a network?* — to be answered concretely
rather than hand-waved.

## Goals

- **Publish, don't just collect.** The measurement is the easy half. This repo
  is about the interface: a public, documented, stable, machine-readable API
  that a third party can build against without asking permission.
- **Provenance as a first-class citizen.** Every station exposes where it is,
  how high, facing what, behind which acoustic vent, calibrated against what and
  when, with photographs of the actual installation. Uncalibrated citizen data
  with good provenance beats calibrated data with none.
- **Ship the derived variables.** Hourly LAeq, hourly LAmax/LAmin, the L90
  background floor, daily profiles, week-over-week trend — and the
  cross-correlations between noise, vibration and dust. These are what people
  actually want; making every consumer recompute them from raw samples is a
  design failure.
- **Be honest about accuracy.** The station targets ±2–3 dB against a reference
  meter, not Class 1. Every response carries that uncertainty explicitly. Data
  that overstates its own precision is worse than no data.
- **Be forkable.** Someone in another city should be able to take the schema,
  point it at their own host, and be interoperable by accident.

## Non-goals

- **No audio.** Not recorded, not buffered, not transmitted. Only aggregate
  levels leave the device. This is a hard architectural boundary, not a policy
  toggle — see [privacy-and-licensing.md](privacy-and-licensing.md).
- **No legal-grade measurement.** Nothing here is admissible as a Class 1
  sound level meter reading, and the API should not be dressed up to imply
  otherwise.
- **No attribution of blame to named parties in the data.** The API publishes
  what a location experienced. It does not publish assertions about which
  contractor caused it. That inference belongs to whoever consumes the data.
- **No general-purpose IoT platform.** This is a narrow schema for a narrow
  problem. Where a general model already exists and fits — OGC SensorThings —
  the design borrows from it rather than competing with it.
- **Not a smartphone app.** Participatory smartphone noise mapping has been
  tried repeatedly and its weaknesses are well documented: uncalibrated
  microphones, wildly varying device response, sampling that follows whoever is
  holding the phone. The premise here is the opposite — one fixed, calibrated,
  continuously-running box in a known location.

## Who the data is for

Roughly in order of how likely they are to actually use it:

| Consumer | What they'd pull | Why it beats what they have |
|---|---|---|
| **The station owner** | Everything, but mostly via Home Assistant | Continuous personal record; away-from-home visibility |
| **Neighbours** | `/summary/daily`, `/events` | A shared factual baseline instead of competing anecdotes |
| **Residents' associations / building committees** | `/summary`, `/events`, `/correlations` | Evidence for a complaint that isn't "it feels loud" |
| **Journalists** | `/summary/daily`, `/events` | Time series with a documented method and a citable licence |
| **Municipal / ministry staff** | `/stations`, `/summary/hourly` | Free supplementary coverage; the Ministry's own city-scale detector pilot suggests appetite |
| **Acoustics and public-health researchers** | `/readings`, `/stations/{id}/about` | Long unbroken series with full provenance; construction-phase data is scarce |
| **Aggregators** (Sensor.Community, OpenAQ, an OGC SensorThings deployment) | `/stations`, `/readings` | A schema deliberately mappable onto theirs |
| **Other would-be station builders** | The whole repo | A worked design so they don't start from zero |

## What success looks like

Deliberately modest, in ascending order of ambition:

1. **One station runs for the duration of a construction project** and produces
   an unbroken, well-documented record. Even if nobody else ever reads it, the
   owner can answer "how loud, when, and is it improving?" with numbers.
2. **The API exists and a second person builds against it** — a dashboard, a
   bot, a plot in an article — without needing to talk to the operator.
3. **A second station appears** in a different part of the city, using the same
   schema, and the two are comparable because provenance is standardised.
4. **The schema is adopted or absorbed upstream** — folded into an existing
   citizen-science network, or serving as the noise profile for an OGC
   SensorThings deployment. Being made redundant by something better is a good
   outcome, not a failure.
5. **The permit-transparency argument lands somewhere.** The measurement half
   of this project is an argument for the disclosure half. See
   [position-permit-transparency.md](position-permit-transparency.md).

## Why "noisycity.org"

It's a placeholder, chosen because it's obviously a placeholder. Using
`example.com` in an API design makes the examples unreadable; using a real
domain implies a service that doesn't exist. `noisycity.org` reads as an actual
host in the examples while being transparently fictional. Every occurrence is a
find-and-replace away from a real deployment.
