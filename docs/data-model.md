# Data model

## Entities

Seven, in dependency order. The first four are borrowed almost directly from
[OGC SensorThings API Part 1: Sensing](https://docs.ogc.org/is/18-088/18-088.html),
which is itself built on ISO 19156 (Observations & Measurements). Where
SensorThings has a name for something, this model uses it — a
`Station` is a SensorThings `Thing`, a `Reading` is an `Observation`. The last
three (`Aggregate`, `Correlation`, `Event`) are additions, because SensorThings
models observations but has no opinion about derived products.

| Entity | SensorThings equivalent | What it is |
|---|---|---|
| **Station** | `Thing` + `Location` | One physical box at one place, operated by one person |
| **Instrument** | `Sensor` | A single piece of measuring hardware inside a station |
| **Datastream** | `Datastream` | One instrument measuring one parameter at one cadence |
| **Reading** | `Observation` | One value, one timestamp, one datastream |
| **Aggregate** | — | A server-computed roll-up over a time window |
| **Correlation** | — | A computed relationship between two datastreams over a window |
| **Event** | — | A detected, bounded occurrence (exceedance, out-of-hours activity) |

### Station

The unit of publication. Everything else hangs off a station.

```jsonc
{
  "id": "jlm-001",                       // stable, human-typeable, never reused
  "name": "Jerusalem — Talpiot balcony",
  "status": "active",                    // active | paused | retired | fault
  "timezone": "Asia/Jerusalem",          // IANA. All local-time rollups use this
  "first_reading_at": "2026-08-14T05:00:00Z",
  "last_reading_at":  "2026-07-25T09:35:00Z",
  "location": {
    "lat": 31.7561,                      // see privacy note below
    "lon": 35.2211,
    "precision_m": 100,
    "elevation_m": 754,
    "height_above_ground_m": 4.2,
    "setting": "residential",            // residential | mixed | commercial | industrial | park
    "description": "Second-floor balcony, west-facing, sheltered by overhang"
  },
  "datastreams": ["jlm-001:noise", "jlm-001:pm", "jlm-001:vibration"],
  "operator": { "type": "individual", "name": "Daniel Rosehill", "contact": "…" },
  "license": "CC-BY-4.0",
  "about_url": "https://noisycity.org/api/v1/stations/jlm-001/about"
}
```

**On coordinates.** Published position is deliberately imprecise.
`precision_m: 100` means the coordinates have been rounded to roughly a 100 m
grid — enough to place a station in a neighbourhood, not enough to identify a
balcony. Sensor.Community does the same thing at registration and it is the
right default; a volunteer's home address is not part of the dataset. A station
owner may opt into finer precision. See
[privacy-and-licensing.md](privacy-and-licensing.md).

### Instrument

The `equipment[]` array served by `/stations/{id}/about`. Machine-readable on
purpose: a consumer filtering for "stations using an ICS-43434 rather than an
INMP441" should not have to parse prose.

```jsonc
{
  "role": "microphone",                  // microphone | particulate | accelerometer | mcu | enclosure | vent | power
  "model": "INMP441",
  "manufacturer": "InvenSense / TDK",
  "interface": "I2S",
  "measures": ["noise"],
  "sensitivity": "-26 dBFS @ 94 dB SPL",
  "notes": "Bottom port behind an IP67 PTFE acoustic vent, facing the site",
  "datasheet_url": "…",
  "installed_at": "2026-08-14",
  "unit_price_usd": 3.27
}
```

Roles are an open vocabulary — an unknown role should be passed through, not
rejected. The point is to describe a real build honestly, including the parts
people usually omit (the vent, the enclosure, the power supply), because those
parts affect the measurement.

### Datastream

One instrument, one parameter, one cadence. This is where measurement metadata
lives, so a `Reading` can stay small.

```jsonc
{
  "id": "jlm-001:noise:laeq_5min",
  "station_id": "jlm-001",
  "parameter": "noise_laeq",
  "unit": "dB(A)",
  "reference": "20 µPa",
  "window_s": 300,
  "interval_s": 300,
  "weighting": "A",                      // A | C | Z
  "instrument": "INMP441",
  "calibration": {
    "offset_db": -1.8,
    "reference_instrument": "GM1356 class-2 SLM",
    "method": "side-by-side, through the assembled enclosure vent",
    "performed_at": "2026-08-16",
    "next_due": "2027-02-16",
    "stated_uncertainty_db": 2.5
  },
  "first_reading_at": "2026-08-16T11:00:00Z",
  "last_reading_at":  "2026-07-25T09:35:00Z"
}
```

`stated_uncertainty_db` is not decoration. It is the difference between a
citizen dataset that a researcher can use and one they cannot.

### Reading

An observation. Small, immutable, and boring by design.

```jsonc
{
  "datastream_id": "jlm-001:noise:laeq_5min",
  "t": "2026-07-25T09:30:00Z",           // window END, always UTC, always RFC 3339
  "v": 71.4,
  "flags": []                            // see quality flags below
}
```

**`t` is the end of the measurement window, never the start or midpoint.** This
is stated in every response and in `/parameters`, because it is the single most
common source of silent off-by-one-window errors when merging time series from
different sources.

### Aggregate

Computed by the publisher (and recomputable by the server), served from
`/summary/*`. Distinct from `Reading` because it has a different provenance: a
reading is what the box measured, an aggregate is what someone calculated.

```jsonc
{
  "station_id": "jlm-001",
  "period": "hour",
  "start": "2026-07-25T08:00:00Z",
  "end":   "2026-07-25T09:00:00Z",
  "local_start": "2026-07-25T11:00:00+03:00",
  "coverage": 0.98,                      // fraction of the window with valid data
  "noise": {
    "laeq": 68.2, "lamax": 91.7, "lamin": 46.3,
    "la10": 73.1, "la50": 66.9, "la90": 52.4
  },
  "pm":        { "pm2_5_mean": 18.4, "pm10_mean": 61.2, "pm10_max": 148.0, "n": 12 },
  "vibration": { "index_mean_mg": 12.8, "index_p95_mg": 74.2, "index_max_mg": 190.5 }
}
```

**`coverage` is mandatory.** An hourly LAeq computed from four minutes of data
is not an hourly LAeq. Every aggregate declares what fraction of its window was
actually observed, and consumers are expected to threshold on it. Aggregates
below `coverage: 0.75` are served but flagged.

### Correlation

The reason for putting three sensor types in one box. Published, not left to the
consumer.

```jsonc
{
  "station_id": "jlm-001",
  "window": { "start": "2026-07-25T05:00:00Z", "end": "2026-07-25T14:00:00Z" },
  "pairs": [
    {
      "a": "noise_laeq", "b": "vib_index",
      "method": "pearson",
      "r": 0.81, "p": 0.0001, "n": 108,
      "lag_s": 0,
      "interpretation": "strong_positive"
    },
    {
      "a": "noise_laeq", "b": "pm10",
      "method": "pearson",
      "r": 0.42, "p": 0.004, "n": 108,
      "lag_s": 900,
      "interpretation": "moderate_positive_lagged"
    }
  ]
}
```

`lag_s` is the shift of *b* relative to *a* that maximises |r|, searched over a
bounded range. It is the interesting field: noise and vibration from drilling
are simultaneous, but airborne dust arrives ~15 minutes later and depends on
wind. A near-zero lag between noise and vibration is evidence the source is
mechanical work at the site; a large lag on PM is evidence the dust is a
downstream consequence rather than a coincidence.

Correlation is reported, never asserted as causation, and `interpretation` is a
coarse label for display convenience only. Consumers get `r`, `p` and `n` and
can draw their own conclusions.

### Event

A bounded occurrence, detected server-side from the aggregates.

```jsonc
{
  "id": "jlm-001:evt:20260725-0612",
  "station_id": "jlm-001",
  "type": "out_of_hours_activity",       // see types below
  "start": "2026-07-25T03:12:00Z",
  "end":   "2026-07-25T04:05:00Z",
  "peak": { "parameter": "noise_lamax", "value": 88.4, "at": "2026-07-25T03:41:00Z" },
  "supporting": { "vib_index_p95_mg": 96.1, "pm10_mean": 71.4 },
  "rule": "laeq_5min > 55 dB(A) for ≥ 15 min within 22:00–07:00 local",
  "confidence": "high"
}
```

Event types: `threshold_exceedance`, `out_of_hours_activity`, `sustained_elevation`,
`vibration_spike`, `dust_episode`, `sensor_fault`, `data_gap`.

`rule` is always included in full. An event is an opinion produced by a
threshold someone chose; publishing the threshold alongside the event is the
difference between evidence and an accusation.

## Parameter vocabulary

Names are lowercase, `snake_case`, and stable. The `noise_*` prefix and the
`LAeq / LA_min / LA_max` shape deliberately echo
[Sensor.Community's DNMS keys](https://sensor.community/en/sensors/dnms/)
(`noise_LAeq`, `noise_LA_min`, `noise_LA_max`) so that mapping in either
direction is mechanical.

### Noise

| Parameter | Unit | Meaning |
|---|---|---|
| `noise_laeq` | dB(A) | Equivalent continuous A-weighted level over the datastream's window |
| `noise_lamax` | dB(A) | Max of 1 s LAeq blocks in the window |
| `noise_lamin` | dB(A) | Min of 1 s LAeq blocks in the window |
| `noise_lapeak` | dB(C) | True peak, C-weighted, for impulsive events |
| `noise_la10` | dB(A) | Level exceeded 10% of the window — "the loud bits" |
| `noise_la50` | dB(A) | Median level |
| `noise_la90` | dB(A) | Level exceeded 90% — the **background floor** |
| `noise_lden` | dB(A) | Day-evening-night level, 24 h, with +5/+10 dB penalties |
| `noise_lnight` | dB(A) | Night level, 23:00–07:00 |
| `noise_laeq_oct_{63…8000}` | dB(A) | Per-octave-band level, centre frequency in Hz |

`noise_la90` earns its place: for construction monitoring, the hour's *floor*
matters as much as its average. An hour where the quietest moment was 52 dB(A)
is an hour in which the site never stopped, and that is invisible in LAeq alone.

### Particulates

| Parameter | Unit | Meaning |
|---|---|---|
| `pm1` | µg/m³ | Particulate matter ≤ 1 µm (not all instruments) |
| `pm2_5` | µg/m³ | Particulate matter ≤ 2.5 µm |
| `pm10` | µg/m³ | Particulate matter ≤ 10 µm — **the one that matters for construction dust** |

Construction dust skews coarse, so PM10 is the primary channel and PM2.5 the
secondary. Laser-scatter sensors over-read in fog and high humidity; readings
taken above ~85% RH carry the `humidity_suspect` flag rather than being dropped.

### Vibration

| Parameter | Unit | Meaning |
|---|---|---|
| `vib_index` | mg | Relative vibration index — sliding-window mean deviation of total acceleration from 1 g, in milli-g |
| `vib_index_p95` | mg | 95th percentile over the aggregation window |
| `vib_ppv` | mm/s | Peak particle velocity — **only** if a station declares a suitable instrument |

**`vib_index` is not PPV and must never be presented as if it were.** PPV in
mm/s is the quantity that DIN 4150-3 and BS 7385-2 define building-damage
thresholds against, and it requires a properly mounted, calibrated geophone or
low-noise accelerometer. A $3 MPU6050 gives a relative index that tracks *when*
drilling happens and roughly *how hard*, which is genuinely useful and is not the
same thing. The API keeps them as separate parameters so no consumer can confuse
them by accident, and `vib_ppv` is simply absent from a station that cannot
honestly produce it. See [metrics-and-standards.md](metrics-and-standards.md).

### Context

| Parameter | Unit | Meaning |
|---|---|---|
| `temp` | °C | Ambient temperature, if the station carries it |
| `humidity` | % RH | Relative humidity — used to flag suspect PM readings |
| `wind_speed` | m/s | Usually pulled from a nearby public station, not measured |

## Quality flags

Every `Reading` and `Aggregate` carries a `flags[]` array. Flags are additive,
never destructive — flagged data is served, not hidden, and the consumer
decides.

| Flag | Meaning |
|---|---|
| `calibration_expired` | Past the datastream's `next_due` date |
| `uncalibrated` | Never calibrated against a reference |
| `humidity_suspect` | PM reading taken above ~85% RH |
| `low_coverage` | Aggregate window less than 75% observed |
| `sensor_fault` | Range/stuck-value check failed |
| `interpolated` | Value filled rather than measured |
| `backfilled` | Arrived late after an outage, out of sequence |
| `provisional` | Not yet through the publisher's validation pass |

## Identifier conventions

- **Station id:** `{city}-{nnn}` — lowercase, short, human-typeable, e.g.
  `jlm-001`. Never reused, even after a station is retired.
- **Datastream id:** `{station_id}:{domain}:{parameter_window}`, e.g.
  `jlm-001:noise:laeq_5min`.
- **Event id:** `{station_id}:evt:{yyyymmdd}-{hhmm}` at the event start.
- **Timestamps:** RFC 3339, always UTC with an explicit `Z`, always the **end**
  of a measurement window. Local-time fields are additional, never substitutes,
  and always carry an offset.

## Mapping to other schemas

| This model | OGC SensorThings | Sensor.Community |
|---|---|---|
| `Station` | `Thing` + `Location` | sensor node (chipID) |
| `Instrument` | `Sensor` | sensor type + pin |
| `Datastream` | `Datastream` + `ObservedProperty` | value type |
| `Reading` | `Observation` | `sensordatavalues` entry |
| `Aggregate` | — (no equivalent) | — |
| `Correlation` | — | — |
| `Event` | — | — |
| `noise_laeq` | `ObservedProperty` "LAeq" | `noise_LAeq` |
| `noise_lamin` / `noise_lamax` | — | `noise_LA_min` / `noise_LA_max` |
| `pm2_5` / `pm10` | — | `P2` / `P1` |

Note that Sensor.Community's PM keys are `P1` for PM10 and `P2` for PM2.5 —
a genuine trap, since the numbers run opposite to the particle sizes. Any
adapter must be tested against real payloads rather than assumed.
