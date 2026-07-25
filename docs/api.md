# API reference

Base URL: `https://noisycity.org/api/v1`

`noisycity.org` is a placeholder. Nothing is deployed. The machine-readable form
of everything below is [`../spec/openapi.yaml`](../spec/openapi.yaml); full
payload examples are in [`../examples/`](../examples/).

## Conventions

| | |
|---|---|
| **Format** | JSON only. `Content-Type: application/json; charset=utf-8` |
| **Auth** | None for reads. `Authorization: Bearer <token>` for ingest |
| **CORS** | `Access-Control-Allow-Origin: *` on all read endpoints |
| **Time** | RFC 3339, UTC, `Z` suffix. Timestamps are the **end** of a measurement window |
| **Versioning** | Path-based `/api/v1`. Additive changes only within a major version |
| **Pagination** | `?limit=` (default 1000, max 10000) + `?cursor=`, opaque cursor |
| **Errors** | RFC 9457 `application/problem+json` |
| **Caching** | `ETag` + `Cache-Control` on every read; conditional GETs honoured |
| **Compression** | gzip and zstd; time series responses are highly compressible |

### Envelope

Every collection response has the same shape. Single-resource responses return
the object directly, with no envelope.

```jsonc
{
  "data": [ /* … */ ],
  "meta": {
    "count": 288,
    "generated_at": "2026-07-25T09:41:12Z",
    "license": "CC-BY-4.0",
    "attribution": "noisycity.org / station jlm-001",
    "disclaimer": "Citizen-operated class-2-equivalent instrumentation. Not a certified measurement."
  },
  "links": {
    "self": "https://noisycity.org/api/v1/…",
    "next": "https://noisycity.org/api/v1/…?cursor=eyJ0IjoiMjAyNi0wNy0yNSJ9",
    "prev": null
  }
}
```

`meta.disclaimer` is on every single response, deliberately. It costs 120 bytes
and it travels with the data into whatever screenshot or spreadsheet the data
ends up in.

### Errors

```jsonc
{
  "type": "https://noisycity.org/problems/window-too-large",
  "title": "Requested window exceeds the raw-reading limit",
  "status": 400,
  "detail": "Raw readings are limited to 7 days per request; requested 31 days. Use /summary/daily for longer windows.",
  "instance": "/api/v1/stations/jlm-001/readings"
}
```

| Status | When |
|---|---|
| 400 | Malformed parameters, window too large, unknown parameter name |
| 401 / 403 | Ingest without or with an invalid token |
| 404 | Unknown station, datastream or event |
| 409 | Ingest of a reading that already exists with a different value |
| 422 | Ingest payload fails validation (out of range, bad timestamp) |
| 429 | Read rate limit — generous, and by IP; no key required |
| 503 | Maintenance; `Retry-After` always set |

---

## Service endpoints

### `GET /about`

Who runs this, under what terms.

```jsonc
{
  "service": "noisycity",
  "version": "1.0.0",
  "description": "Public API for citizen-derived urban environmental data — noise, particulates, vibration",
  "operator": { "name": "…", "contact": "…", "country": "IL" },
  "station_count": 1,
  "reading_count": 1284391,
  "coverage": { "first_reading_at": "2026-08-14T05:00:00Z", "cities": ["Jerusalem"] },
  "license": "CC-BY-4.0",
  "source_code": "https://github.com/danielrosehill/noisycity-api-blueprint",
  "hardware_design": "https://github.com/danielrosehill/esp32-porch-decibel-monitor",
  "openapi": "https://noisycity.org/api/v1/openapi.json",
  "disclaimer": "…"
}
```

### `GET /parameters`

The parameter dictionary, served rather than only documented — so a client can
render units and definitions without hardcoding them.

```jsonc
{
  "data": [
    {
      "name": "noise_laeq",
      "unit": "dB(A)",
      "reference": "20 µPa",
      "domain": "noise",
      "description": "Equivalent continuous A-weighted sound pressure level over the stated window",
      "standard": "IEC 61672-1 / ISO 1996-1",
      "typical_range": [30, 100],
      "timestamp_semantics": "end_of_window"
    }
  ]
}
```

### `GET /health`

`{"status":"ok","stations_reporting":1,"stations_stale":0,"last_ingest_at":"…"}`

---

## Station endpoints

### `GET /stations`

| Query param | Type | Notes |
|---|---|---|
| `bbox` | `minLon,minLat,maxLon,maxLat` | Same convention as OpenAQ |
| `near` | `lat,lon` | Combine with `radius_m` |
| `radius_m` | int | Default 5000 |
| `status` | enum | `active` (default), `paused`, `retired`, `fault`, `any` |
| `parameter` | string | Only stations with a datastream for this parameter |
| `city` | string | |

Returns an array of Station objects — see
[data-model.md](data-model.md#station) and
[`examples/stations-list.json`](../examples/stations-list.json).

### `GET /stations/{id}`

One station record.

### `GET /stations/{id}/about` ⭐

The provenance dossier. **The endpoint this design cares most about**, and the
one most comparable APIs don't have.

Environmental data from an uncertified, volunteer-operated station is worth
exactly as much as what you know about the station. A reading of 71 dB(A) means
one thing from a microphone at 4 m facing a construction site across open air,
and something quite different from one at 1 m behind a parapet wall. Most
citizen-science APIs bury this in a free-text "description" field, if they carry
it at all. Here it is structured, mandatory, and versioned.

```jsonc
{
  "station_id": "jlm-001",
  "name": "Jerusalem — Talpiot balcony",
  "summary": "Second-floor west-facing balcony, 4.2 m above ground, ~40 m from the boundary of an active residential construction site. Microphone faces the site with clear line of sight.",

  "location": {
    "lat": 31.7561, "lon": 35.2211,
    "precision_m": 100,
    "note": "Coordinates rounded to ~100 m for the operator's privacy",
    "elevation_m": 754,
    "height_above_ground_m": 4.2,
    "setting": "residential",
    "timezone": "Asia/Jerusalem"
  },

  "siting": {
    "mounting": "Enclosure screwed rigidly to the balcony railing post",
    "orientation_deg": 265,
    "orientation_note": "Microphone vent bearing, degrees true — faces the site",
    "shelter": "Under a concrete overhang; not rain-exposed",
    "line_of_sight_to_source_m": 40,
    "known_local_sources": ["A/C condenser ~6 m north", "street 20 m west"],
    "reflective_surfaces": "Balcony wall 1.1 m behind the mic; expect some build-up at low frequencies",
    "acoustic_path": "IP67 PTFE breathable vent plug over the mic port, downward-facing (~0.5–1 dB insertion loss, absorbed into the calibration offset)",
    "pm_air_path": "Downward intake and exhaust, Luftdaten pattern — rain-safe by orientation, not sealed"
  },

  "photographs": [
    {
      "url": "https://noisycity.org/media/jlm-001/install-wide.jpg",
      "thumbnail_url": "https://noisycity.org/media/jlm-001/install-wide-thumb.jpg",
      "caption": "Enclosure on the railing, wide view showing the balcony and the site beyond",
      "kind": "context",
      "taken_at": "2026-08-14",
      "bearing_deg": 265,
      "license": "CC-BY-4.0"
    },
    { "kind": "enclosure_exterior", "caption": "Vent plug and downward air paths", "…": "…" },
    { "kind": "enclosure_interior", "caption": "Board layout, mic isolation, accelerometer mount", "…": "…" },
    { "kind": "view_from_sensor", "caption": "What the microphone faces", "…": "…" },
    { "kind": "calibration",       "caption": "Reference SLM alongside the assembled enclosure", "…": "…" }
  ],

  "equipment": [
    { "role": "mcu",         "model": "Seeed XIAO ESP32C6", "interface": "wifi", "unit_price_usd": 8.33, "installed_at": "2026-08-14" },
    { "role": "microphone",  "model": "INMP441", "manufacturer": "InvenSense / TDK", "interface": "I2S",
      "measures": ["noise"], "sensitivity": "-26 dBFS @ 94 dB SPL",
      "notes": "Bottom port behind PTFE vent; per-unit calibration applied", "unit_price_usd": 3.27 },
    { "role": "particulate", "model": "Nova SDS011", "interface": "UART", "measures": ["pm2_5", "pm10"],
      "notes": "Duty-cycled ~30 s per 5 min to preserve laser life", "unit_price_usd": 17.50 },
    { "role": "accelerometer", "model": "MPU6050", "interface": "I2C", "measures": ["vib_index"],
      "notes": "Rigidly mounted. Produces a RELATIVE index in mg — not PPV in mm/s", "unit_price_usd": 2.58 },
    { "role": "enclosure",   "model": "ABS IP65 junction box 150×110×70 mm", "unit_price_usd": 4.50 },
    { "role": "vent",        "model": "IP67 PTFE breathable vent plug M12", "unit_price_usd": 2.00 },
    { "role": "power",       "model": "5 V 1 A USB-C PSU via PG7 gland", "notes": "Mains, from the balcony's waterproof port", "unit_price_usd": 6.00 }
  ],

  "firmware": {
    "platform": "ESPHome",
    "version": "2026.6.2",
    "noise_component": "stas-sl/esphome-sound-level-meter",
    "audio_recording": false,
    "note": "No audio is stored or transmitted. Only aggregate levels leave the device."
  },

  "calibration": [
    {
      "datastream": "jlm-001:noise:laeq_5min",
      "offset_db": -1.8,
      "reference_instrument": "GM1356 class-2 sound level meter",
      "method": "Side-by-side over 30 min of mixed traffic and site noise, measured through the assembled enclosure and vent — not the bare microphone",
      "performed_at": "2026-08-16",
      "next_due": "2027-02-16",
      "stated_uncertainty_db": 2.5
    },
    { "datastream": "jlm-001:pm:*",        "method": "None. PM values are trend-only, uncalibrated.", "stated_uncertainty": "unquantified" },
    { "datastream": "jlm-001:vibration:*", "method": "Baseline subtraction only. Relative index; no absolute calibration.", "stated_uncertainty": "unquantified" }
  ],

  "operator": { "type": "individual", "name": "…", "contact": "…", "since": "2026-08-14" },
  "maintenance_log_url": "https://noisycity.org/api/v1/stations/jlm-001/maintenance",
  "license": "CC-BY-4.0",
  "hardware_design": "https://github.com/danielrosehill/esp32-porch-decibel-monitor",
  "limitations": [
    "Class-2-equivalent at best; not a certified measurement",
    "Microphone response is flat only from roughly 100 Hz to 10 kHz — treat extreme octave bands as comparative, not absolute",
    "PM sensors over-read in fog and above ~85% RH",
    "Vibration is a relative index in mg, NOT peak particle velocity in mm/s"
  ]
}
```

Three things to note about the shape:

- **`equipment[]` carries prices.** Unusual for an API, deliberate here. The
  entire premise is that anyone can replicate this for well under $100, and a
  machine-readable BOM makes that claim checkable rather than rhetorical.
- **`limitations[]` is required and non-empty.** A station that claims no
  limitations is misconfigured.
- **`photographs[]` has a `kind` enum**, so a client can reliably show "what the
  microphone faces" next to a chart. Five kinds:
  `context`, `enclosure_exterior`, `enclosure_interior`, `view_from_sensor`,
  `calibration`.

### `GET /stations/{id}/datastreams`

The station's datastreams with their calibration metadata — see
[data-model.md](data-model.md#datastream).

---

## Reading endpoints

### `GET /stations/{id}/readings/latest`

The most recent value for every datastream. This is the high-traffic endpoint —
a dashboard tile, a bot, a status page.

```jsonc
{
  "station_id": "jlm-001",
  "generated_at": "2026-07-25T09:41:12Z",
  "readings": {
    "noise_laeq_5min":  { "v": 71.4, "unit": "dB(A)", "t": "2026-07-25T09:35:00Z", "age_s": 372, "flags": [] },
    "noise_lamax_60min":{ "v": 91.7, "unit": "dB(A)", "t": "2026-07-25T09:00:00Z", "age_s": 2472, "flags": [] },
    "noise_la90_60min": { "v": 52.4, "unit": "dB(A)", "t": "2026-07-25T09:00:00Z", "age_s": 2472, "flags": [] },
    "pm2_5":            { "v": 18.4, "unit": "µg/m³", "t": "2026-07-25T09:35:00Z", "age_s": 372, "flags": [] },
    "pm10":             { "v": 61.2, "unit": "µg/m³", "t": "2026-07-25T09:35:00Z", "age_s": 372, "flags": [] },
    "vib_index":        { "v": 12.8, "unit": "mg",    "t": "2026-07-25T09:40:50Z", "age_s": 22,  "flags": [] }
  },
  "staleness": { "max_expected_age_s": 600, "is_stale": false }
}
```

`age_s` and the explicit `staleness` block exist so a consumer never has to
compute freshness from clock arithmetic against a server whose clock they don't
trust. Publishing is on a ~5 minute cadence, so `latest` is normally 0–10
minutes old and says so.

### `GET /stations/{id}/readings`

Raw time series.

| Query param | Notes |
|---|---|
| `from`, `to` | RFC 3339. Default: last 24 h |
| `parameter` | Comma-separated, e.g. `noise_laeq,vib_index`. Default: all |
| `window` | Filter by datastream window, e.g. `5min`, `1h` |
| `format` | `json` (default) or `csv` |
| `limit`, `cursor` | Pagination |

Capped at **7 days per request** for raw readings — beyond that, `/summary/*` is
the right resource and the error says so. The `csv` format is not a
sop to spreadsheet users; it is the format researchers and journalists actually
want, and offering it removes a whole class of "can you just export this for me"
requests.

Response uses a columnar shape for the series, which compresses far better than
an array of objects at this length:

```jsonc
{
  "station_id": "jlm-001",
  "parameter": "noise_laeq",
  "unit": "dB(A)",
  "window_s": 300,
  "timestamp_semantics": "end_of_window",
  "t": ["2026-07-25T09:00:00Z", "2026-07-25T09:05:00Z", "2026-07-25T09:10:00Z"],
  "v": [66.1, 74.8, 71.4],
  "flags": [[], [], []],
  "meta": { "…": "…" }
}
```

### `GET /stations/{id}/readings/{domain}`

Convenience filters — `noise`, `particulates`, `vibration`. Identical semantics,
narrower default parameter set. Purely ergonomic.

---

## Computed endpoints

The separation between these and `/readings` is the design point: `/readings` is
what the instrument reported, `/summary` and `/correlations` are what a
computation produced. Different provenance, different trust, different cache
lifetimes, and — when someone eventually disagrees with a number — different
places to look.

### `GET /stations/{id}/summary/hourly`

The headline product. Per-hour LAeq, LAmax, LAmin, percentiles, PM means, and
vibration statistics, with mandatory coverage.

| Query param | Notes |
|---|---|
| `from`, `to` | Default: last 7 days |
| `tz` | `utc` (default) or `local` — controls hour boundaries, not just display |
| `min_coverage` | Drop hours below this fraction. Default 0 (return everything, flagged) |

```jsonc
{
  "data": [
    {
      "start": "2026-07-25T08:00:00Z",
      "end":   "2026-07-25T09:00:00Z",
      "local_start": "2026-07-25T11:00:00+03:00",
      "coverage": 0.98,
      "noise": { "laeq": 68.2, "lamax": 91.7, "lamin": 46.3, "la10": 73.1, "la50": 66.9, "la90": 52.4 },
      "pm":        { "pm2_5_mean": 18.4, "pm10_mean": 61.2, "pm10_max": 148.0, "n": 12 },
      "vibration": { "index_mean_mg": 12.8, "index_p95_mg": 74.2, "index_max_mg": 190.5 },
      "flags": []
    }
  ]
}
```

### `GET /stations/{id}/summary/daily`

Same shape, daily windows, plus the day-level indicators that only make sense
over 24 h:

```jsonc
{
  "date": "2026-07-24",
  "coverage": 0.99,
  "noise": {
    "laeq_24h": 63.4,
    "lday": 68.1, "levening": 61.2, "lnight": 49.8,
    "lden": 69.9,
    "lamax_24h": 94.2,
    "loudest_hour_local": "08:00",
    "quietest_hour_local": "04:00"
  },
  "pm":        { "pm2_5_mean": 15.1, "pm10_mean": 52.7, "pm10_max": 210.3, "hours_above_pm10_50": 9 },
  "vibration": { "index_mean_mg": 8.2, "index_p95_mg": 61.0, "active_hours": 9 },
  "events": 3
}
```

`lden` is computed with the standard +5 dB evening and +10 dB night penalties.
Because the day/evening/night boundaries are local-time concepts, the `tz`
parameter genuinely changes the numbers — not only their labels.

### `GET /stations/{id}/summary/weekly`

Week-over-week aggregates plus a trend slope. This is the "is anything
improving?" endpoint, and for a construction project it is the one a resident
actually cares about.

```jsonc
{
  "week_start": "2026-07-20",
  "noise": { "laeq_mean": 62.8, "delta_vs_previous_db": -1.4, "trend_db_per_week": -0.9 },
  "pm":    { "pm10_mean": 48.2, "delta_vs_previous_pct": -12.1 },
  "vibration": { "index_mean_mg": 7.4, "active_hours_total": 51, "delta_vs_previous_hours": -6 }
}
```

### `GET /stations/{id}/summary/profile`

Time-of-day profile: mean and percentile levels for each hour-of-day across a
window. Feeds a heatmap, and answers "when is it loud?" rather than "how loud
is it?".

```jsonc
{
  "window": { "from": "2026-06-25", "to": "2026-07-25" },
  "tz": "Asia/Jerusalem",
  "hours": [
    { "hour": 6, "laeq_mean": 54.1, "laeq_p90": 62.0, "n_days": 30, "pm10_mean": 31.2, "vib_index_mean_mg": 2.1 },
    { "hour": 7, "laeq_mean": 66.9, "laeq_p90": 74.8, "n_days": 30, "pm10_mean": 44.0, "vib_index_mean_mg": 9.8 }
  ]
}
```

### `GET /stations/{id}/correlations` ⭐

The three-sensors-in-one-box payoff. See
[data-model.md](data-model.md#correlation) for the schema and the meaning of
`lag_s`.

| Query param | Notes |
|---|---|
| `from`, `to` | Default: last 7 days |
| `pairs` | e.g. `noise_laeq:vib_index`. Default: all available pairs |
| `method` | `pearson` (default) or `spearman` |
| `max_lag_s` | Lag search bound. Default 3600 |
| `resolution` | Series resolution for the computation. Default `5min` |

Every response carries `r`, `p`, `n` and the searched lag range, and an explicit
`caveats[]` block:

```jsonc
{
  "caveats": [
    "Correlation is not causation. A shared external driver (time of day, weather) can produce a high r with no physical link.",
    "The lag search is over a bounded range; a maximum at the edge of that range may indicate the true lag lies outside it.",
    "Vibration is a relative index in mg, not PPV. Its correlation with noise says nothing about structural damage risk."
  ]
}
```

### `GET /stations/{id}/events`

Detected occurrences. Filterable by `type`, `from`/`to`, `min_confidence`.

Every event carries its `rule` in full — see
[data-model.md](data-model.md#event). An event without its threshold is an
accusation; an event with its threshold is evidence.

---

## Ingest

### `POST /ingest/{station_id}/readings`

The only authenticated endpoint. Called by the publisher container, never by a
station directly — the station has no internet credentials and does not need
any.

```
Authorization: Bearer <per-station token>
Content-Type: application/json
Idempotency-Key: jlm-001:2026-07-25T09:35:00Z
```

```jsonc
{
  "station_id": "jlm-001",
  "publisher": { "software": "noisycity-publisher", "version": "0.3.1" },
  "batch": [
    { "datastream_id": "jlm-001:noise:laeq_5min", "t": "2026-07-25T09:35:00Z", "v": 71.4, "flags": [] },
    { "datastream_id": "jlm-001:pm:pm10_5min",    "t": "2026-07-25T09:35:00Z", "v": 61.2, "flags": [] }
  ]
}
```

Response `202 Accepted`:

```jsonc
{
  "accepted": 2, "rejected": 0, "duplicates": 0,
  "next_expected_by": "2026-07-25T09:50:00Z",
  "rejections": []
}
```

Notes on the ingest design:

- **Idempotent.** Retrying a batch after a network failure is safe. Re-sending a
  reading with the *same* value is a no-op; re-sending with a *different* value
  is a `409` — corrections require an explicit `PUT` with a reason, so the
  record can't be quietly rewritten.
- **Batched and backfill-friendly.** After an outage, the publisher sends
  everything it buffered. Out-of-order timestamps are expected and accepted, and
  arrive flagged `backfilled`.
- **Partial acceptance.** One bad reading does not reject the batch. Rejections
  are itemised with reasons so the publisher can log and move on.
- **`next_expected_by`** lets the server flag a station as stale on a schedule
  the station itself declared, rather than a global guess.

### `POST /ingest/{station_id}/about`

Station metadata is pushed by the owner, not edited through a web UI. The
`about` document is versioned and every version is retained — so a chart from
2026 can be read against the siting that was true in 2026, not the siting that
is true when someone reads it.

---

## Proposed: permit endpoints

**This does not exist and cannot currently be built, because the underlying data
is not published by anyone.** It is specified here because specifying it is the
argument. See
[position-permit-transparency.md](position-permit-transparency.md).

### `GET /permits`

```jsonc
{
  "data": [{
    "id": "il-jlm-2026-04871",
    "authority": "Jerusalem Municipality",
    "site": { "address": "…", "lat": 31.7558, "lon": 35.2216, "boundary": { "type": "Polygon", "coordinates": [] } },
    "activity": "excavation_and_rock_drilling",
    "permitted_hours": [
      { "days": "sun-thu", "from": "07:00", "to": "19:00" },
      { "days": "fri",     "from": "07:00", "to": "14:00" }
    ],
    "valid_from": "2026-05-01",
    "valid_until": "2026-10-31",
    "extensions": [{ "granted_at": "2026-07-01", "new_valid_until": "2026-10-31", "reason": "…" }],
    "conditions_url": "…",
    "complaints_channel": "…",
    "source": { "publisher": "…", "retrieved_at": "…", "url": "…" }
  }]
}
```

### `GET /stations/{id}/permits`

Permits whose site boundary falls within a radius of the station — the join
that makes an out-of-hours event actionable rather than merely annoying.

The four fields that matter, and that no resident in Jerusalem can currently
look up for the site next to them: **`permitted_hours`**, **`valid_from`**,
**`valid_until`**, and **`extensions[]`**.

---

## Design decisions, and the alternatives rejected

| Decision | Why | Rejected alternative |
|---|---|---|
| Raw and computed as separate resources | Different provenance and trust; a disputed number has one obvious place to look | One `/data` endpoint with an `aggregation=` parameter — conflates measurement with calculation |
| `/about` as a full structured dossier | Uncertified data is only usable with provenance | A free-text `description` field, as most citizen APIs have |
| Columnar time series (`t[]`, `v[]`) | 3–5× smaller than an array of objects over a week of 5-min data | Array of `{t, v}` objects — friendlier to read, materially worse to transfer |
| Window-**end** timestamps everywhere | One convention, stated in every response | Window-start; or worse, mixing the two |
| No API key for reads | The intended audience stops at a signup form | Free-tier keys, as OpenAQ requires |
| Coverage on every aggregate | An hourly LAeq from 4 minutes of data is not an hourly LAeq | Silently returning partial aggregates |
| `vib_index` and `vib_ppv` as distinct parameters | Prevents a relative index being read as a damage-threshold quantity | One `vibration` parameter with a units field |
| Correlations published, not derived by clients | It's the entire reason for a multi-sensor box | Leave it to consumers — guarantees nobody does it |
| Rules published inside events | Makes an event checkable | Bare event types |
| Idempotent, itemised-rejection ingest | Backfill after an outage must be safe and lossless | Fire-and-forget POST |
| Versioned `about` documents | Siting changes; old charts must stay interpretable | Mutable station metadata |
| Path versioning (`/api/v1`) | Legible in a URL a human pastes into an email | Header negotiation |
