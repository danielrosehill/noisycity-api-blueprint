# Open questions

Decisions deliberately not made. Each one is a real fork, not a formality —
listed so that whoever picks this up (including the author, later) knows where
the design is soft.

## Strategic

### 1. Should this service exist at all, or should the effort go upstream?

The strongest conclusion from [landscape.md](landscape.md) is that
Sensor.Community already has the network, the ingest, the registration flow and
the volunteers. What it lacks is the provenance layer and the derived products —
which is a much smaller thing to build, and one that would benefit far more
people as a contribution than as a competitor.

**Three options:**

| | Pros | Cons |
|---|---|---|
| **Run noisycity.org** | Full control of the schema; can ship `/about` and `/correlations` immediately | One more half-abandoned citizen-science endpoint in a field that already has several |
| **Contribute upstream to Sensor.Community** | Existing volunteers; existing consumers; the DNMS ingest path already works | Slow; schema changes need consensus; the derived-products idea may simply not fit their model |
| **Publish via an OGC SensorThings service** | Standards-compliant; institutionally credible; researchers already have tooling | Heavier; no `Aggregate`/`Correlation` entities so the derived products need an extension anyway |

**Current lean:** build the publisher container so it can target *all three*, and
decide later. The schema in [data-model.md](data-model.md) is deliberately
mappable onto both alternatives for exactly this reason. **Not yet decided.**

### 2. Who actually wants this data?

[concept.md](concept.md) lists eight consumer types. That list is reasoning from
first principles, not from anyone having asked. Before building a service,
someone should ask: the Ministry's Noise and Radiation Prevention Division, the
Jerusalem municipality's environmental unit, an Israeli acoustics researcher,
and a couple of neighbours. If the honest answer is "nobody outside this
building", the correct design is much smaller — a static JSON file on a CDN.

### 3. One station or a network?

Everything here is designed for a network but justified by one station. If it
stays at one station, most of the design is over-engineering — though
over-engineering that costs nothing, since it's all documentation. The threshold
question is whether a second person in Jerusalem ever builds one.

## Data model

### 4. CC-BY-4.0 or ODbL for the measurements?

Argued in [privacy-and-licensing.md](privacy-and-licensing.md). CC-BY is
proposed because ODbL's share-alike obligations on derived databases would deter
journalists and municipal staff. NoiseCapture chose ODbL and is not obviously
wrong. **Could reasonably go either way.**

### 5. Should raw 1 s LAeq ever be published?

Currently the API's finest published resolution is 5 minutes. One-second data
is 300× the volume, is genuinely useful for characterising impulsive events —
and carries slightly more information about the character of sounds, which
touches the privacy boundary. Options: never publish it; publish on request for
named research use; publish for bounded windows around detected events.

### 6. Do octave bands belong in the public API at all?

They are the single most useful thing for distinguishing machinery rumble from
cutting, and they multiply the payload by eight. Also the most defensible place
to draw a privacy line if one is needed. Currently in the parameter vocabulary
but not in any default response.

### 7. What are the right event-detection thresholds?

`/events` publishes its `rule` with every event, which makes the choice
transparent — but the choice still has to be made. Candidate anchors: Israeli
night guideline (background + 5 dB, with background operationalised as measured
LA90); the 1979 equipment standard (80 dBA at 15 m, an emission limit that
doesn't translate directly to a receiver position); WHO figures (which don't
cover construction). None fits cleanly. **This is the largest unresolved
technical question in the repo.**

### 8. Should `/events` exist before there's a permit register?

An "out of permitted hours" event currently encodes an *assumed* permitted-hours
window, since the real one isn't published. That assumption is stated in `rule`,
but it is still an assumption doing load-bearing work. Alternative: publish only
`sustained_elevation` and `threshold_exceedance`, and leave hours-based
inference to consumers.

## Technical

### 9. Where should aggregation actually happen?

[architecture.md](architecture.md) puts it in the publisher container, so a
station owner can withhold raw data and the ingest payload stays small. The cost
is that the server can't fully audit the computation. A hybrid — publisher
computes, server recomputes and flags disagreements where raw data is available
— is probably right and is not designed.

### 10. What happens when a station is recalibrated?

Do historical readings get the new offset retroactively? Almost certainly not —
they were measured under the old one. But then a series has a discontinuity at
each calibration, and consumers need to know where. Proposal: versioned
calibration records in `about`, plus a `calibration_epoch` field on readings.
**Not designed.**

### 11. Humidity for PM flagging — measured or fetched?

Currently proposed as fetched from a nearby public station, following the
hardware repo's decision to drop the BME280. That means the `humidity_suspect`
flag depends on a third-party source that may be kilometres away and may go
down. A $2 sensor would make it local and self-contained. Revisit if PM data
turns out to matter more than expected.

### 12. Is a `FeatureOfInterest` needed?

OGC SensorThings has one; this model omits it, because the feature of interest
is always "the air at the station". If stations ever become mobile, or if a
station monitors a specific named site rather than its own position, it would be
needed. Adding it later is a breaking change to the mapping, not to this API.

### 13. Time zones and DST

Israel observes DST. Local-time rollups (`tz=local`, and the whole Lden
calculation) therefore have 23- and 25-hour days twice a year. The design says
"IANA `Asia/Jerusalem`" and stops there. Someone has to decide what a "daily"
aggregate means on those two days, and whichever answer is chosen must be
documented in the response.

## Deployment

### 14. Where does the public API run?

Options range from "container on the same home server behind a Cloudflare
tunnel" to "small VPS" to "static JSON regenerated on a schedule and served from
object storage". The static option is genuinely attractive: at one station and
5-minute cadence, the entire dataset is small, and pre-rendered JSON has no
runtime, no database and no attack surface. It costs the query flexibility
(`from`/`to`, `bbox`) that the spec assumes.

### 15. Media hosting for photographs

`/about` references image URLs. They need to live somewhere with EXIF stripped
on upload, stable URLs, and cheap egress. Object storage plus a CDN is the
obvious answer; not specified.

### 16. Should there be a reference publisher implementation in this repo?

The repo is deliberately design-only. A working publisher container would make
it real — and would also turn a stable design document into software that needs
maintaining. Probably a separate repo when the hardware exists.
