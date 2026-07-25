// noisycity — API blueprint
// Styling matched to danielrosehill/esp32-porch-decibel-monitor/plan.typ

#let indigo   = rgb("#2B304D")
#let coral    = rgb("#F58258")
#let rosewood = rgb("#AA697D")
#let purple   = rgb("#5F4FA2")

#set document(
  title: "noisycity — Blueprint for a Public API for Citizen-Derived Urban Environmental Data",
  author: "Daniel Rosehill",
)
#set text(font: "IBM Plex Sans", size: 10pt, fill: black)
#set page(
  margin: (x: 2.2cm, y: 2.4cm),
  footer: context [
    #set text(size: 8pt, fill: indigo)
    #grid(
      columns: (1fr, 1fr, 1fr),
      align: (left, center, right),
      [Document: Daniel Rosehill · License: MIT],
      [#counter(page).display("1 / 1", both: true)],
      [25/07/26],
    )
  ],
)
#set par(justify: true, leading: 0.62em)
#set heading(numbering: "1.1")

#show heading.where(level: 1): it => {
  v(0.7em)
  text(fill: indigo, size: 15pt, weight: "bold", it)
  v(0.25em)
}
#show heading.where(level: 2): it => {
  v(0.45em)
  text(fill: purple, size: 11.5pt, weight: "semibold", it)
  v(0.12em)
}
#show heading.where(level: 3): it => {
  v(0.35em)
  text(fill: rosewood, size: 10.5pt, weight: "semibold", it)
  v(0.08em)
}
#show link: set text(fill: purple)
#show raw: set text(font: "IBM Plex Mono", size: 8.5pt)

#set table(stroke: 0.5pt + indigo.lighten(60%), inset: 6pt)
#show table.cell.where(y: 0): set text(weight: "semibold", fill: white)
#let th(..cells) = table.header(..cells.pos().map(c => table.cell(fill: indigo, c)))

#let callout(title, body, colour: coral) = block(
  width: 100%,
  fill: colour.lighten(88%),
  stroke: (left: 2.5pt + colour),
  inset: 9pt,
  radius: 2pt,
)[
  #text(weight: "semibold", fill: colour.darken(25%), size: 9.5pt)[#title] \
  #text(size: 9.5pt)[#body]
]

// ─────────────────────────────────────────────────────── title block

#v(1.6cm)
#align(center)[
  #text(size: 24pt, weight: "bold", fill: indigo)[noisycity]
  #v(0.2cm)
  #text(size: 13pt, fill: purple)[A blueprint for a public API for \ citizen-derived urban environmental data]
  #v(0.9cm)
  #text(size: 10pt)[Noise · Particulates · Vibration]
  #v(0.2cm)
  #text(size: 9.5pt, fill: indigo.lighten(20%))[
    Volunteer-operated monitoring of construction impact — Jerusalem
  ]
  #v(1.1cm)
  #text(size: 9pt)[
    #link("https://github.com/danielrosehill/noisycity-api-blueprint")[danielrosehill/noisycity-api-blueprint] \
    Hardware: #link("https://github.com/danielrosehill/esp32-porch-decibel-monitor")[danielrosehill/esp32-porch-decibel-monitor]
  ]
  #v(0.5cm)
  #text(size: 9pt, fill: indigo)[Daniel Rosehill · 25 July 2026 · Draft 1]
]

#v(1.2cm)

#callout(
  "Read this first",
  [This is a *planning document*. No service is deployed and no station is yet
   built. `noisycity.org` is a placeholder domain chosen because it is
   transparently fictional while still reading as a real host in the examples —
   every occurrence is a find-and-replace away from a real deployment.],
  colour: rosewood,
)

#v(0.4cm)

#callout(
  "On accuracy — stated once here and repeated throughout",
  [The station described is built from commodity MEMS sensors costing under
   \$100. Noise measurement targets *±2–3 dB* against a class-2 reference meter
   and is *not* a certified measurement under IEC 61672-1. Particulates are
   trend-only and uncalibrated. Vibration is a *relative index in milli-g and is
   not peak particle velocity* — it must never be compared against DIN 4150-3 or
   BS 7385-2 damage thresholds. Every API response carries this in its body, not
   only in its documentation.],
)

#pagebreak()

#outline(depth: 2, indent: 1.2em)

#pagebreak()

// ─────────────────────────────────────────────────────── part 1: the idea

= The concept

== In one paragraph

A volunteer puts a small, weatherproof, mains-powered sensor on their balcony.
It measures A-weighted sound level continuously, particulate matter every few
minutes, and structural vibration at high rate. The readings go two places at
once: into the volunteer's own Home Assistant — private, immediate, theirs — and
into a small container on their own server whose only job is to validate,
aggregate and periodically publish to a public API. That API serves raw
readings, server-computed aggregates, cross-parameter correlations, and a rich
provenance record for every station, so that a number in dB(A) arrives with
enough context to be believed.

== The two problems this responds to

*There is no easy way to contribute urban noise data.* Weather has a dozen
volunteer networks. Air quality has Sensor.Community and OpenAQ — a documented
BOM, a registration form, and a public API others already consume. Noise has
academic pilots and finished apps. If you build a good noise station today,
there is no obvious living place to send its data.

*Construction noise is unmeasured, and its duration is unknowable.* Jerusalem is
being built at pace. The regulatory framework exists — the Abatement of
Nuisances Regulations (Unreasonable Noise) 1990, a 1992 companion on permitted
operating times, a 1979 equipment emission standard, and a Jerusalem municipal
by-law — but from a resident's side of the wall almost none of it is legible.
You cannot look up whether the site next door has a permit, what it permits, or
when it expires. And nobody is measuring, so any complaint reduces to one
person's word against another's.

One station does not fix either problem. It does two smaller things worth doing:
it produces an actual record of what one location experienced, and it forces the
design question — *what would the data interface look like if this were a
network?* — to be answered concretely rather than hand-waved.

== The gap, in a table

#table(
  columns: (1.6fr, 1fr, 1fr, 1fr),
  th([], [Noise], [Air quality], [Weather]),
  [Turnkey volunteer network], [Partial], [*Yes*], [*Yes*],
  [Documented public read API], [Partial], [*Yes*], [*Yes*],
  [Standard parameter vocabulary], [Weak], [*Yes*], [*Yes*],
  [Structured station provenance], [*No*], [Weak], [Moderate],
  [Derived products served], [*No*], [*Yes*], [*Yes*],
  [Cross-parameter correlation], [*No*], [*No*], [n/a],
)

The right-hand columns are what this project is trying to give the left-hand one.

== What was found in the field

The full survey is in `docs/landscape.md`. In summary:

#table(
  columns: (1fr, 0.7fr, 2.2fr),
  th([Project], [Status], [Why it doesn't close the gap]),
  [*Sensor.Community + DNMS*], [Active], [The closest existing answer, and the reason to contribute upstream rather than compete. But its 1/3-octave and second-interval data never reach the network — the richest output stops at the LAN. No vibration, no cross-parameter products, and provenance is limited to node type and rounded coordinates.],
  [*NoiseCapture / OnoMap*], [Active], [Institutionally serious — Université Gustave Eiffel and CNRS, OGC WMS/WFS, ODbL raw data, contributors in 175+ countries. But fundamentally *participatory and mobile*: short uncalibrated tracks from a phone, not a fixed station at a known height and orientation.],
  [*SONYC*], [2016–2022], [The most rigorous demonstration that dense urban acoustic monitoring produces actionable data — and a demonstration of the failure mode this project reacts to. The volunteer pathway was audio annotation on Zooniverse, not deployment, and the infrastructure ended with the grant.],
  [*Hush City*], [Active], [Strongest evidence that citizen noise data can reach policy documents (EC JRC, WHO/UN-Habitat). Maps quiet rather than noise, and its own docs are candid that smartphone levels "may not be entirely accurate".],
  [*Sons al Balcó*], [Campaigns], [Explicitly proposes combining citizen campaigns with objective levels from public IoT acoustic sensor networks — the hybrid model this design assumes.],
  [*Smart Citizen*], [Active], [A genuine buy-a-kit-and-contribute path, but noise is one broadband channel among many, without the LAeq/LAmax/L90 family or the calibration rigour a noise complaint needs.],
)

#callout(
  "The gap is narrower than it first appears",
  [It is mostly a *schema and provenance gap*, not an absence of prior art. The
   ingest network exists. What is missing is (a) structured, mandatory station
   provenance and (b) published derived products. Both are much smaller things
   to build — and much better things to contribute upstream than to duplicate.],
  colour: purple,
)

== Israel: the local picture

- *No END-equivalent strategic noise mapping.* Israel is not an EU member; no national strategic noise map under END methodology was found.
- The Ministry of Environmental Protection runs a *"Quiet Cities"* programme and, with the National Digital Israel Initiative, has piloted small noise detectors in *Kfar Saba, Petah Tikva, Rishon LeZion and Lod* — measurement-based city-scale noise maps. *Jerusalem is not among them.*
- The night-hours construction guideline deems disturbance to occur where construction plus background exceeds the *Background Noise Level + 5 dB* — but, as the ACOUSTICS 2019 paper _"Noise in A Big City — Is Jerusalem Different?"_ observes, the Background Noise Level is *not clearly defined*. A regulation hinging on an undefined quantity is hard to enforce and easy to dispute. This is a direct argument for publishing a measured `noise_la90` background floor as a first-class parameter.
- A *2024 State Comptroller report* found local authorities handling noise complaints with, in some cases, *no accredited inspectors at all* — a capacity problem rather than an attitude problem.
- In a survey cited in the _Israel Law Review_, *52.5%* of Israelis named noise as the major deficiency of their environment, against 3.7% naming air quality or odour. Noise is the environmental complaint Israelis care most about and the one with the least data behind it.

#pagebreak()

= Proposed hardware deployment

The device is designed in full in the companion repository
#link("https://github.com/danielrosehill/esp32-porch-decibel-monitor")[esp32-porch-decibel-monitor];
this section is the summary needed to make the API design legible.

== The station

A weatherproofed balcony sensor, mains-powered from an existing waterproof
power port, running stock ESPHome with no custom firmware.

#table(
  columns: (0.8fr, 1fr, 0.7fr, 1.8fr),
  th([Role], [Part], [Interface], [Notes]),
  [MCU], [Seeed XIAO ESP32C6], [Wi-Fi], [802.15.4 radio present but unused — keeps a Zigbee battery variant a reflash away],
  [Microphone], [INMP441 I2S MEMS], [I2S], [Continuous 48 kHz capture; A-weighting and LAeq windows computed on-device],
  [Particulates], [Nova SDS011], [UART], [Duty-cycled ~30 s per 5 min so the laser survives the dust it measures],
  [Vibration], [MPU6050], [I2C], [Sampled at 10 Hz, reduced on-device to a relative index in milli-g. *Rigidly mounted* — compliant mounting would filter out the signal of interest],
  [Enclosure], [ABS 150×110×70 mm], [—], [Weather-*resistant*, not sealed: the PM sensor must breathe],
  [Acoustic path], [M12 ePTFE vent plug], [—], [Downward-facing over the mic port; ~0.5–1 dB insertion loss, absorbed into calibration],
  [PM air path], [Downward intake + exhaust], [—], [Luftdaten pattern — rain-safe by orientation],
  [Power], [5 V USB via PG7 gland], [—], [~0.5–0.6 W average. No battery],
)

== What the station computes on-device

#table(
  columns: (1.1fr, 1fr, 2.4fr),
  th([Output], [Window], [Notes]),
  [LAeq], [1 s / 5 / 30 / 60 min], [A-weighted, via SOS filter groups. Each window costs nothing extra — it is one sensor entry per window over a single I2S stream],
  [LAmax / LAmin], [1 s blocks over 60 min], [LAmin is the hour's noise *floor* — "the site never went quiet" is visible even when averages look tame],
  [Octave bands], [optional], [63 Hz–8 kHz from the same microphone. Machinery rumble vs. cutting whine, no extra hardware],
  [PM2.5 / PM10], [5 min], [Duty-cycled],
  [Vibration index], [10 s], [Sliding-window mean deviation of total acceleration from 1 g],
)

#callout(
  "The hard privacy rule",
  [*No audio is recorded, buffered to disk, or transmitted — at any stage, by
   any component.* Samples exist only in a ring buffer for the duration of the
   on-device DSP. What leaves the device are scalars. There is no endpoint in
   this API that accepts audio and no code path that could produce one. This is
   an architectural boundary, not a configuration option: a device that *could*
   record but promises not to is a policy; a device that *cannot* is a design.
   Full-FFT analysis is out of scope partly for this reason.],
  colour: rosewood,
)

== Estimated cost

Prices verified against real listings on 24 July 2026 and carried over from the
hardware repository's BOM, which holds a concrete listing URL per line.

#table(
  columns: (2.4fr, 0.6fr, 0.8fr, 1.6fr),
  th([Line], [Qty], [Cost], [Note]),
  [Seeed XIAO ESP32C6], [2], [\$16.66], [Working unit + spare],
  [ESP32 DEVKIT V1 (WROOM-32)], [2], [\$10.14], [C6-compatibility insurance + bench spares],
  [INMP441 I2S mic module], [3], [\$9.81], [\$3.27/pc; keep the best-calibrating unit],
  [Nova SDS011 PM2.5/PM10], [1], [\$20.50], [Typical band \$20.50–24],
  [MPU6050 (GY-521)], [1], [\$2.58], [Rigid mounting required],
  [ABS box ~150×110×70 mm], [1], [\$5.50], [Upsized to hold the SDS011],
  [M12 ePTFE vent plug pack], [1], [\$6.29], [Mic acoustic path; pack incl. nuts],
  [5 V USB adapter + cable], [1], [\$4.00], [Buy locally],
  [PG7 cable glands], [1 pk], [\$1.00], [],
  [Silicone intake tube], [1], [\$1.50], [Local / on-hand],
  [Wire, standoffs, desiccant], [1], [\$2.50], [],
  table.cell(colspan: 2, fill: indigo.lighten(88%))[*Station total*],
  table.cell(fill: indigo.lighten(88%))[*≈ \$81*],
  table.cell(fill: indigo.lighten(88%))[Noise + dust + vibration],
  [GM1356 sound level meter], [1], [\$37.31], [*Optional but strongly advised* — calibration reference. Real price \$37–45; beware \$90 listings for the same unit],
  table.cell(colspan: 2, fill: coral.lighten(85%))[*Full order incl. calibration meter*],
  table.cell(fill: coral.lighten(85%))[*≈ \$118*],
  table.cell(fill: coral.lighten(85%))[One-off; the meter is reusable],
)

Variants: noise-only is *≈ \$53*; noise + dust is *≈ \$78*; the vibration add-on
is *+\$2.58*. Running cost is electricity at roughly 0.5 W — under a dollar a
year — plus whatever the public API is hosted on, which at one station and
5-minute cadence could be a static JSON file on object storage.

#callout(
  "Why the cost matters to the API design",
  [The `equipment[]` array served by `/stations/{id}/about` carries
   `unit_price_usd` per line. That is unusual for an API and deliberate here:
   the entire premise is that anyone can replicate a station for well under
   \$100, and a machine-readable BOM makes that claim *checkable* rather than
   rhetorical.],
  colour: purple,
)

== The two-sink architecture

The station publishes to Home Assistant *and* to a publisher container as two
parallel, mutually unaware paths. Chaining them — station → HA → automation →
public API — would be simpler and is how most people would build it. It is the
wrong shape here.

#table(
  columns: (1fr, 2.6fr),
  th([Reason], [Detail]),
  [Different failure owners], [Home Assistant gets updated, restarted and rebuilt. A public feed that silently stops because someone upgraded HA on a Tuesday leaves a hole nobody notices for a week],
  [Different retention needs], [HA's recorder downsamples aggressively by design. The publishing path wants full resolution retained until upstream has accepted it],
  [Different trust boundaries], [HA holds credentials for locks and cameras. The component that talks to the public internet on a schedule should not live inside it],
  [Portability], [A volunteer without Home Assistant should still be able to contribute. HA becomes optional; the publisher container is the only required piece],
)

Implementation is unglamorous: ESPHome speaks its native API to Home Assistant
*and* publishes the same sensors to MQTT. Two subscribers, one publisher, no
coupling.

=== Publisher container — five jobs

#table(
  columns: (0.9fr, 3fr),
  th([Job], [Detail]),
  [Buffer], [Subscribe to MQTT, write every reading to a local time-series store],
  [Validate], [Range and stuck-sensor checks; apply the calibration offset. *Flag rather than silently drop*],
  [Aggregate], [Roll up into hourly/daily products including percentiles (L10, L50, L90) the station does not compute],
  [Publish], [`POST` on an interval — 5 min for latest values, hourly for aggregates],
  [Survive outages], [Retry queue with backoff; backfill on reconnection. *The local store is the source of truth; the API is a mirror*],
)

Aggregating here rather than server-side keeps the ingest payload small and lets
a station owner publish only aggregates while withholding full-resolution data —
so a station that publishes hourly aggregates alone is a first-class
participant, not a degraded one.

#pagebreak()

// ─────────────────────────────────────────────────────── part 2: the api

= The API blueprint

Base URL `https://noisycity.org/api/v1`. Reads are public and unauthenticated;
ingest is not. The machine-readable form is `spec/openapi.yaml`; worked payloads
for every endpoint are in `examples/`.

== The surface

#table(
  columns: (1.9fr, 2.3fr),
  th([Endpoint], [Returns]),
  [`GET /about`], [Service, operator, coverage, licence],
  [`GET /parameters`], [Parameter dictionary with units and definitions],
  [`GET /stations`], [All stations — `bbox`, `near`, `status`, `parameter` filters],
  [`GET /stations/{id}`], [One station record],
  [`GET /stations/{id}/about`], [*Provenance dossier*: siting, photographs, `equipment[]`, calibration, limitations],
  [`GET /stations/{id}/readings/latest`], [Most recent value per datastream, with explicit staleness],
  [`GET /stations/{id}/readings`], [Raw time series, columnar, JSON or CSV],
  [`GET /stations/{id}/summary/hourly`], [Hourly LAeq, LAmax, LAmin, L10/L50/L90, PM, vibration — with coverage],
  [`GET /stations/{id}/summary/daily`], [Daily aggregates including Lden / Lday / Levening / Lnight],
  [`GET /stations/{id}/summary/weekly`], ["Is anything improving?" — deltas and trend slope],
  [`GET /stations/{id}/summary/profile`], ["When is it loud?" — hour-of-day profile],
  [`GET /stations/{id}/correlations`], [*Noise ↔ vibration ↔ dust, with lags*],
  [`GET /stations/{id}/events`], [Exceedances and out-of-hours activity, each with its rule],
  [`GET /permits`], [*Proposed* — returns `501`; see the position section],
  [`POST /ingest/{id}/readings`], [Publisher → API. Authenticated, idempotent, backfill-tolerant],
)

== The three decisions worth arguing about

=== Raw readings and computed variables are separate resources

`/readings` is what the box measured. `/summary` and `/correlations` are what a
computation produced. Different provenance, different trust levels, different
cache lifetimes — and, when someone eventually disputes a number, different
places to look.

OpenAQ v3 reached the same conclusion independently: its rollups
(`measurements`, `hours`, `days`, `years`) are first-class resources rather than
a query parameter, and its own documentation warns that aggregating on the fly
from raw measurements can time out with an HTTP 408. That is a good argument for
materialising aggregates at publish time.

=== `/about` is a first-class endpoint, not a footnote

Environmental data from an uncertified station is worth exactly as much as what
you know about the station. A reading of 71 dB(A) means one thing from a
microphone at 4 m facing a construction site across open air, and something
quite different from one at 1 m behind a parapet wall.

Most citizen-science APIs bury this in a free-text description field, if they
carry it at all. Here it is structured, mandatory and versioned — `?at=` returns
the version in force at a given instant, so a chart from last year stays
interpretable against the siting that was true when it was recorded.

#table(
  columns: (1fr, 2.6fr),
  th([Block], [Contents]),
  [`location`], [Coordinates *rounded to ~100 m by default* with the rounding declared; elevation; height above ground; setting],
  [`siting`], [Mounting rigidity, microphone bearing in degrees true, shelter, line of sight to source, known local sources, reflective surfaces, acoustic path, PM air path],
  [`photographs`], [Typed by `kind`: `context`, `enclosure_exterior`, `enclosure_interior`, `view_from_sensor`, `calibration`. EXIF stripped server-side on ingest],
  [`equipment`], [Machine-readable BOM — role, model, interface, what it measures, notes, and unit price],
  [`firmware`], [Platform, version, and `audio_recording: false` as a machine-checkable assertion],
  [`calibration`], [Per-datastream: offset, reference instrument, method, date performed, date next due, stated uncertainty],
  [`limitations`], [*Required and non-empty.* A station claiming no limitations is misconfigured],
)

=== Correlation is a published product, not an exercise for the reader

The whole reason for putting a microphone, a dust sensor and an accelerometer in
one box is that construction impact shows up in all three at once. The API ships
the cross-correlations and lags directly.

#table(
  columns: (1.1fr, 0.5fr, 0.6fr, 2.4fr),
  th([Pair], [r], [lag], [Reading]),
  [`noise_laeq` ↔ `vib_index`], [0.81], [0 s], [Simultaneous. Consistent with mechanical work at a fixed nearby source rather than passing traffic],
  [`noise_laeq` ↔ `pm10`], [0.42], [900 s], [Dust arrives ~15 min later — a downstream consequence, not a coincidence. The lag depends on wind and is not stable across days],
  [`noise_laeq` ↔ `pm2_5`], [0.11], [—], [No significant relationship, as expected: construction dust skews coarse],
)

`lag_s` is the interesting field. Every response ships `r`, `p`, `n`, the
searched lag range, and a `caveats[]` block — including the reminder that
5-minute intervals are not independent samples, so the p-values are optimistic.

#callout(
  "Correlation is reported, never asserted as causation",
  [A shared external driver — time of day, working hours, weather — can produce
   a high _r_ with no direct physical link. And a noise–vibration correlation
   says nothing whatsoever about structural damage risk, because `vib_index` is
   not PPV.],
)

== The measurement vocabulary

Names deliberately echo Sensor.Community's DNMS keys (`noise_LAeq`,
`noise_LA_min`, `noise_LA_max`) so that mapping in either direction is
mechanical.

#table(
  columns: (1.2fr, 0.7fr, 2.6fr),
  th([Parameter], [Unit], [Meaning]),
  [`noise_laeq`], [dB(A)], [Equivalent continuous A-weighted level. *Energy-averaged* — two hours at 60 and 80 dB(A) give 77, not 70],
  [`noise_lamax` / `lamin`], [dB(A)], [Max / min of 1 s blocks in the window],
  [`noise_la10` / `la50`], [dB(A)], [Exceeded 10% / 50% of the window],
  [`noise_la90`], [dB(A)], [Exceeded 90% — *the background floor*],
  [`noise_lden` / `lnight`], [dB(A)], [Day-evening-night with +5/+10 dB penalties; night level],
  [`noise_laeq_oct_*`], [dB(A)], [Per-octave-band, 63 Hz–8 kHz],
  [`pm10`], [µg/m³], [*The primary channel for construction dust*, which skews coarse],
  [`pm2_5`], [µg/m³], [Secondary. The SDS011 under-reads at low PM2.5],
  [`vib_index`], [mg], [*Relative* index. Not PPV],
  [`vib_ppv`], [mm/s], [Peak particle velocity. Published *only* by stations declaring a suitable calibrated instrument],
)

=== Why `noise_la90` earns its place

For construction monitoring the background floor is often more diagnostic than
the average. An hour whose quietest moment was 52 dB(A) is an hour in which the
site never fell silent — invisible in LAeq, which a few loud events can dominate
while long quiet stretches pull it back down.

It also connects directly to Israeli regulation: the night-hours guideline
hinges on a "Background Noise Level" the regulation never defines. A
continuously measured LA90 is the most defensible operational answer to "what is
the background here?"

=== Why `vib_index` and `vib_ppv` are kept strictly apart

DIN 4150-3 and BS 7385-2 define building-damage guide values against *peak
particle velocity* in mm/s, measured on three orthogonal axes at the building
base — indicatively 20–50 mm/s for industrial structures, 5–20 mm/s for
residential, 3–10 mm/s for sensitive or historic buildings. A \$2.58 MPU6050
produces nothing comparable.

#table(
  columns: (1fr, 1fr),
  th([`vib_index` is good for], [`vib_index` must never be used for]),
  [When drilling happens, at 10 s resolution], [Any statement about structural damage risk],
  [Roughly how hard, versus this same station yesterday], [Any comparison against DIN 4150-3 or BS 7385-2],
  [Distinguishing site work from street noise], [Any comparison between two different stations],
)

Hence: separate parameters, never interconverted; `vib_ppv` simply *absent* from
a station that cannot honestly produce it, rather than present with a caveat;
and mounting rigidity recorded in `/about`, because a foam-mounted accelerometer
filters out exactly the signal of interest.

== Conventions

#table(
  columns: (0.9fr, 3fr),
  th([], []),
  [Time], [RFC 3339, UTC, `Z`. Timestamps mark the *end* of a measurement window — stated in every response, because this is the commonest source of silent off-by-one-window errors when merging series],
  [Coverage], [*Mandatory on every aggregate.* An hourly LAeq computed from four minutes of data is not an hourly LAeq. Below 0.75 it is served but flagged],
  [Flags], [Additive, never destructive. Flagged data is served, not hidden; the consumer decides. `calibration_expired`, `uncalibrated`, `humidity_suspect`, `low_coverage`, `sensor_fault`, `interpolated`, `backfilled`, `provisional`],
  [Series shape], [Columnar (`t[]`, `v[]`, `flags[]`) — 3–5× smaller than an array of objects over a week of 5-minute data],
  [Auth], [*None for reads.* The moment a resident, journalist or municipal employee hits a signup form, most of them stop. Bearer token per station for ingest],
  [Errors], [RFC 9457 `application/problem+json`],
  [Disclaimer], [In `meta` on *every* response. It costs 120 bytes and it travels with the data into whatever screenshot or spreadsheet the data ends up in],
)

== Ingest

Called by the owner's publisher container, never by the station — *the station
holds no internet credentials.* A compromised station gets an attacker onto a
home network, which is bad, but does not let them publish false data attributed
to that station.

- *Idempotent.* Retrying after a network failure is safe. Re-sending a reading with the same value is a no-op; with a *different* value it returns `409` — corrections require an explicit call with a stated reason, so the record cannot be quietly rewritten.
- *Batched and backfill-friendly.* Out-of-order timestamps are expected after an outage and arrive flagged `backfilled`.
- *Partial acceptance.* One bad reading does not reject the batch; rejections are itemised with reasons.
- *`next_expected_by`* lets the server flag staleness against the cadence the station itself declared.

== Standards mapping

#table(
  columns: (1fr, 1.1fr, 1.1fr),
  th([This model], [OGC SensorThings], [Sensor.Community]),
  [`Station`], [`Thing` + `Location`], [sensor node (chipID)],
  [`Instrument`], [`Sensor`], [sensor type + pin],
  [`Datastream`], [`Datastream` + `ObservedProperty`], [value type],
  [`Reading`], [`Observation`], [`sensordatavalues` entry],
  [`Aggregate` / `Correlation` / `Event`], [— no equivalent], [— no equivalent],
  [`noise_laeq`], [`ObservedProperty` "LAeq"], [`noise_LAeq`],
  [`pm2_5` / `pm10`], [—], [`P2` / `P1`],
)

#callout(
  "A trap worth naming",
  [Sensor.Community's PM keys are *`P1` for PM10 and `P2` for PM2.5* — the
   numbers run opposite to the particle sizes. Any adapter must be tested
   against a real payload rather than assumed.],
)

The first four entities are borrowed directly from OGC SensorThings Part 1:
Sensing, itself built on ISO 19156 (Observations & Measurements). SensorThings'
OData query surface is *not* adopted: it is powerful and it is a significant
barrier for the "journalist with curl" consumer this design prioritises. A
compliant façade can sit in front of the same store later.

Worth noting that SensorThings has a gap this project also hits: no concept of
entity ownership. The HydroServer implementation had to add `Organization`,
`Person` and `ThingAssociation` entities. A volunteer network needs the same,
which is why `operator` is a first-class field on `Station`.

#pagebreak()

= The position: permit transparency <permits>

#callout(
  "This section is advocacy, not analysis",
  [Everything else in this document is a technical design that stands or falls
   on its own merits. This is the author's opinion about policy, stated openly
   so it can be weighed, disagreed with, or ignored. The API design would be
   identical if the motivation were purely academic.],
  colour: rosewood,
)

== The asymmetry

If a large residential project begins next to your building, here is what you
can currently find out: how long it will last — nothing reliable; what hours it
may work — the regulations exist but are nowhere a resident will encounter them,
and are not site-specific; whether *this* site has a permit for noise-generating
work and until when — nothing; whether that permit has been extended — nothing.

You can wake up one morning to rock drilling twenty metres from your bedroom and
have no way of learning when it will stop. That asymmetry is the objection. Not
the noise — the fact that the noise is open-ended in a way that only appears
open-ended from one side of the wall.

== Four claims, in descending confidence

+ *Noise-generating construction should require a time-bounded permit* — with an explicit expiry date, distinct from the building permit. Not "expected duration". An expiry.
+ *Its essential terms should be public and machine-readable* — site and boundary, activity class, permitted hours, valid-from, valid-until, every extension with date and reason, complaints channel. None of these are commercially sensitive: they describe a permission granted by a public authority to impose a burden on the public.
+ *Exceeding it should carry a meaningful financial penalty* — a permit whose breach costs less than compliance is a schedule, not a constraint. *This is the weakest claim and the one held with least confidence*; penalty design is genuinely hard and over-penalising delays housing people need.
+ *Residents should be notified before the noisy phase begins* — in plain language, to the affected radius.

== Why build a station rather than write a letter

"It's very loud" is an opinion, and it is met — reasonably — with the observation
that construction is loud and that the city has to be built. That exchange goes
nowhere and both sides are partly right.

"LAeq exceeded 70 dB(A) for six hours on 23 of the last 30 days, with a
background floor never falling below 52 dB(A), and work began before 07:00 on
nine occasions" is a different kind of statement. It can be checked. It can be
wrong. It can be argued with on the merits.

And the measurement makes the transparency gap concrete: once a station produces
out-of-hours events, the absence of a permit register stops being an abstract
governance criticism and becomes an operational problem. You have detected that
work occurred at 03:12. *You cannot determine whether it was permitted, because
that information is not published anywhere.*

== What this is not claiming

Not that construction should be prevented or slowed — Jerusalem needs housing.
Not that any specific contractor or site is acting unlawfully; the API is
deliberately designed to describe *places*, not actors. Not that citizen sensor
data should be legally binding — it shouldn't; its proper role is to establish
that a formal measurement is warranted. Not that municipal officials are
indifferent — the 2024 State Comptroller finding of authorities with no
accredited inspectors is a capacity problem, and published permits would
*reduce* the enforcement burden by letting residents self-serve.

== The proposed endpoint

`GET /permits` is specified in the OpenAPI document and returns `501 Not
Implemented`, because no authority publishes the underlying data. It is in the
spec *as an argument*: it is harder to claim publication is impractical once the
twelve fields have been written down.

#table(
  columns: (1fr, 2.6fr),
  th([Field], [Why it matters]),
  [`permitted_hours`], [What "out of hours" actually means for this site],
  [`valid_from` / `valid_until`], [*The field nobody can obtain today.* Answers "when does this end?"],
  [`extensions[]`], [Extension is normal. Extension *without a record* is the problem. A site extended four times is telling residents something true and useful],
  [`site.boundary`], [Lets a station join its own events against the permits near it],
)

#pagebreak()

= Status and open questions

== Where this stands

#table(
  columns: (0.4fr, 3fr),
  th([], [Item]),
  [✓], [Landscape research — what exists and where the gap is],
  [✓], [Architecture: two-sink design, station → HA + publisher → public API],
  [✓], [Data model, parameter vocabulary, full endpoint design],
  [✓], [OpenAPI 3.1 spec and worked example payloads for every endpoint],
  [✓], [Position paper on construction permit transparency],
  [ ], [Build and site the station — hardware repo, parts not yet ordered],
  [ ], [Reference implementation of the publisher container],
  [ ], [Decide whether to run a service at all, or contribute the schema upstream],
  [ ], [Find out who actually wants this data],
)

== The three questions that matter most

=== Should this service exist at all?

The strongest conclusion from the landscape survey is that Sensor.Community
already has the network, the ingest, the registration flow and the volunteers.
What it lacks is the provenance layer and the derived products — a much smaller
thing to build, and one that would benefit far more people as a contribution
than as a competitor.

#table(
  columns: (1fr, 1.4fr, 1.4fr),
  th([Option], [Pros], [Cons]),
  [Run `noisycity.org`], [Full schema control; ship `/about` and `/correlations` immediately], [One more half-abandoned citizen-science endpoint in a field that already has several],
  [Contribute upstream], [Existing volunteers and consumers; DNMS ingest already works], [Slow; schema changes need consensus; derived products may not fit their model],
  [Publish via OGC SensorThings], [Standards-compliant; researchers already have tooling], [Heavier; no `Aggregate`/`Correlation` entities, so an extension is needed anyway],
)

*Current lean:* build the publisher so it can target all three, and decide
later. The schema is deliberately mappable onto both alternatives for exactly
this reason.

=== Who actually wants this data?

The consumer list in this document is reasoning from first principles, not from
anyone having asked. Before building a service, someone should ask: the
Ministry's Noise and Radiation Prevention Division, the Jerusalem municipality's
environmental unit, an Israeli acoustics researcher, and a couple of neighbours.
If the honest answer is "nobody outside this building", the correct design is
much smaller — a static JSON file on a CDN.

=== What are the right event-detection thresholds?

`/events` publishes its rule with every event, which makes the choice
transparent — but the choice still has to be made, and no candidate anchor fits
cleanly. The Israeli night guideline hinges on an undefined background. The 1979
equipment standard (80 dBA at 15 m) is an *emission* limit that does not
translate to a receiver position. WHO 2018 does not cover construction at all.
*This is the largest unresolved technical question in the project.*

== Other open questions

CC-BY-4.0 or ODbL for the measurements · whether to publish raw 1 s LAeq ·
whether octave bands belong in the public API · whether `/events` should exist
before a permit register does · where aggregation should actually happen ·
what happens to historical readings when a station is recalibrated · humidity
measured locally or fetched · DST and what a "daily" aggregate means on 23- and
25-hour days · where the API runs · media hosting for photographs · whether a
reference publisher implementation belongs in this repo.

All are elaborated in `docs/open-questions.md`.

#v(0.8cm)
#line(length: 100%, stroke: 0.5pt + indigo.lighten(50%))
#v(0.3cm)

#text(size: 8.5pt, fill: indigo)[
  *Repositories* ·
  #link("https://github.com/danielrosehill/noisycity-api-blueprint")[noisycity-api-blueprint] (this document) ·
  #link("https://github.com/danielrosehill/esp32-porch-decibel-monitor")[esp32-porch-decibel-monitor] (hardware) \
  *Sources* · Full citations, including the Sensor.Community DNMS documentation,
  OpenAQ and OGC SensorThings specifications, WHO 2018 guidelines, DIN 4150-3 /
  BS 7385-2 summaries, the ACOUSTICS 2019 Jerusalem paper and the 2024 Israeli
  State Comptroller report, are listed in `docs/landscape.md`. Research
  conducted 25 July 2026. \
  *Caveat* · Prices are listing snapshots from 24 July 2026. All measurement
  values in this document and in `examples/` are illustrative and invented; no
  station has yet been built.
]
