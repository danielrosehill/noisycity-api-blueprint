# Privacy and licensing

A microphone on a balcony, publishing to the internet, in a residential
neighbourhood. The privacy design is not an afterthought here — it is a
constraint that shapes the architecture.

## The hard rule: no audio, ever

**No audio is recorded, buffered to disk, or transmitted. At any stage. By any
component.**

This is an architectural boundary, not a configuration option:

- The station computes sound *levels* on-device from the I2S stream. Samples
  live in a ring buffer for the duration of the DSP and are overwritten.
- What leaves the device are scalars: LAeq, LAmax, LAmin, percentiles, and
  optionally per-octave-band levels. Numbers, not signal.
- There is **no endpoint that accepts audio**, no field that carries it, and no
  code path that could be enabled to produce it. Adding one would require
  changing the firmware, the publisher and the API schema together.
- Full-FFT spectral analysis is explicitly out of scope in the
  [hardware plan](https://github.com/danielrosehill/esp32-porch-decibel-monitor)
  partly on effort grounds and partly because streaming audio to a server for
  analysis crosses this line. Octave-band levels give most of the diagnostic
  value and remain aggregate numbers.

**Why this matters more than it might seem.** A device that could record but
promises not to is a policy. A device that cannot record is a design. In a
residential setting, where the microphone points across a street at other
people's windows, only the second is defensible — and it is what makes the
project explainable to a neighbour in one sentence.

Every station's `about` document carries `firmware.audio_recording: false`
explicitly, so the guarantee is machine-checkable rather than only documented.

**A caveat stated honestly:** octave-band levels at fine time resolution carry
*some* information about the character of a sound. They cannot reconstruct
speech and they are not a recording, but they are not literally zero
information either. If per-second octave-band data were ever published (it is
not currently in the design — only windowed aggregates are), this is the point
that would need re-examining.

## Location privacy

Published coordinates are **rounded to roughly a 100 m grid by default**, with
the rounding declared in the payload (`precision_m: 100`).

That is enough to place a station in a neighbourhood, to compare it with other
stations, and to relate it to a construction site. It is not enough to identify
which balcony, or which flat, or who lives there. Sensor.Community rounds
coordinates at registration for the same reason, and it is the right default.

- A station owner may opt into finer precision. They must opt in; it is never
  the default and never applied retroactively without their action.
- `height_above_ground_m` is published because it materially affects the
  measurement — but at 100 m coordinate precision it does not narrow the
  location usefully.
- `orientation_deg` is published for the same reason. It reveals a bearing, not
  a position.
- **Photographs are the real risk**, not coordinates. See below.

## Photographs

The `/about` endpoint serves photographs because provenance without images is
much weaker — "microphone faces the site with clear line of sight" is a claim,
and a photograph of what the microphone faces is evidence.

Rules for what gets published:

- **No identifiable people.** Not in any frame, at any distance.
- **No house numbers, street signs, letterboxes or vehicle plates** in the
  frame. Crop or blur before upload.
- **No neighbours' windows or interiors** in the `view_from_sensor` shot. If the
  view cannot be photographed without them, publish a narrower crop or a
  description instead.
- **Strip EXIF on upload.** Camera GPS is far more precise than the deliberately
  rounded coordinates, and it would silently undo the whole location-privacy
  design. This is the publisher's job, enforced server-side on ingest — not left
  to the owner remembering.
- The station owner reviews and approves every image before publication and can
  withdraw any of them at any time.

## The station owner's own data

A distinction that is easy to lose:

- **The Home Assistant path is entirely private.** Full-resolution history, the
  owner's dashboards and automations, never touched by the public path. Nothing
  in this design gives anyone else access to it.
- **The publisher container is under the owner's control**, on their own server.
  They choose what is published: they can publish aggregates only and withhold
  full-resolution readings, and the API is designed so that a station with only
  hourly aggregates is a first-class participant rather than a degraded one.
- **Withdrawal must actually work.** A station owner can request deletion of
  their station and all its data. Because the data will have been downloaded and
  redistributed under an open licence by then, deletion from the API cannot
  claw it back — which is exactly why the licence, the rounding and the
  photograph rules matter *before* publication rather than after.

## What is inherently observable, and can't be hidden

Worth being straightforward about, because a station owner should understand it
before deploying:

- **Occupancy is partially inferable.** A vibration index and indoor-adjacent
  noise floor can hint at whether a home is occupied. The mitigations are
  coarse: aggregation to 5-minute windows minimum for published data, and the
  fact that a balcony sensor is dominated by outdoor sources.
- **The neighbourhood's soundscape is published.** That is the entire point, and
  it is data about a shared public environment rather than about individuals.
  But a very quiet residential street where one flat has a loud party is a case
  where a level series says something about identifiable neighbours. There is no
  clean technical fix; the honest answer is that windowed aggregates make it
  coarse, and that this project's siting (facing a construction site, in a
  noisy urban setting) makes it a marginal concern in practice.

## Licensing

Three separate things, deliberately licensed separately.

| What | Proposed licence | Why |
|---|---|---|
| **This repo** — docs, schema, OpenAPI spec, examples | **MIT** | Maximum reuse. Someone forking the schema for another city should have no friction |
| **Measurements** served by the API | **CC-BY-4.0** | Attribution matters for citizen data — provenance is the whole value proposition. ODbL was the alternative |
| **Photographs** in `/about` | **CC-BY-4.0**, per-image, station owner's choice | The owner took them and may have views |

**On ODbL versus CC-BY for the measurements.** NoiseCapture releases its raw
data under the Open Database License, which is a reasonable choice and has
share-alike properties that keep derived databases open. CC-BY is proposed here
instead for one reason: the intended consumers include journalists and municipal
staff, and ODbL's share-alike obligations on derived databases are a genuine
deterrent to exactly those users. Attribution is the term worth insisting on;
share-alike is the term worth trading away. **This is a decision that could
reasonably go the other way** and it is listed in
[open-questions.md](open-questions.md).

Every response carries its licence and attribution in `meta`, so the terms
travel with the data rather than living only in documentation nobody read.

## Ingest security

- **One bearer token per station**, held by the publisher container, rotatable
  by the owner without touching the station firmware.
- **The station itself holds no internet credentials.** It publishes to the LAN
  and stops. A compromised station gets an attacker onto someone's home network,
  which is bad, but it does not get them the ability to publish false data
  attributed to that station.
- **Ingest is idempotent, and corrections are explicit.** Re-sending a reading
  with a different value returns `409` rather than silently overwriting;
  amending a published value requires an explicit call with a stated reason, and
  the change is retained. A public record that can be quietly rewritten is not a
  record.
- **Rate limiting on ingest** by station, sized against the station's declared
  cadence.

## Reads are open, and stay open

No API key, no signup, no accounts for reading. Rate limiting is by IP and
generous.

This is a deliberate trade. It means no usage analytics and no ability to
contact consumers about breaking changes — both real costs. It is accepted
because the moment a resident, a journalist or a municipal employee hits a
signup form, most of them stop, and the entire purpose of the project is that
the data reaches them.
