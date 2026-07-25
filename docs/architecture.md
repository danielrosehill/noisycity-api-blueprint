# Architecture

## Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│  BALCONY                                                            │
│                                                                     │
│   ┌───────────────────────────────────────────┐                     │
│   │  Station  (ESP32 + INMP441 + SDS011 +     │                     │
│   │            MPU6050, ESPHome firmware)     │                     │
│   │                                           │                     │
│   │  On-device DSP: A-weighting, LAeq/max/min │                     │
│   │  windows, vibration index, PM duty cycle  │                     │
│   └───────────────┬───────────────────────────┘                     │
│                   │ Wi-Fi. Aggregates only — no audio, ever.        │
└───────────────────┼─────────────────────────────────────────────────┘
                    │
        ┌───────────┴───────────┐
        │                       │
        ▼  ESPHome native API   ▼  MQTT topic  noisycity/<station>/…
┌──────────────────┐    ┌──────────────────────────────────────┐
│ Home Assistant   │    │  Publisher container                 │
│                  │    │  (owner's server — Docker)           │
│ Private. Owner's │    │                                      │
│ dashboards,      │    │  ① subscribe / buffer to local DB    │
│ automations,     │    │  ② validate + apply calibration      │
│ long-term stats. │    │  ③ compute aggregates & correlations │
│                  │    │  ④ POST batch on an interval         │
│ Never a          │    │  ⑤ retry queue if the API is down    │
│ dependency of    │    └──────────────┬───────────────────────┘
│ the public path. │                   │ HTTPS + bearer token
└──────────────────┘                   ▼
                          ┌───────────────────────────────┐
                          │  noisycity.org  public API    │
                          │                               │
                          │  /api/v1/stations             │
                          │  /api/v1/…/readings           │
                          │  /api/v1/…/summary            │
                          │  /api/v1/…/correlations       │
                          │  /api/v1/…/about              │
                          └───────────────┬───────────────┘
                                          │ public, unauthenticated, CORS-open
                                          ▼
                       dashboards · researchers · journalists ·
                       neighbours · aggregators · bots
```

## The load-bearing decision: two independent sinks

The station publishes to Home Assistant **and** to the publisher container as
two parallel, unaware-of-each-other paths. It would be simpler to chain them —
station → HA → some HA automation → public API — and that is how most people
would build it. It's the wrong shape here, for four reasons:

1. **Different owners of the failure.** Home Assistant is a living system that
   gets updated, restarted, broken and rebuilt. If a public data feed silently
   stops because someone upgraded HA on a Tuesday, the record has a hole in it
   and nobody notices for a week.
2. **Different retention needs.** HA's recorder is tuned for a home dashboard;
   long-term statistics downsample aggressively and by design. The publishing
   path wants the full-resolution series kept until it has been accepted
   upstream, which is a database question, not a home-automation question.
3. **Different trust boundaries.** HA holds credentials for locks, cameras and
   everything else in the house. A component whose job is to talk to the public
   internet on a schedule should not live inside it.
4. **Portability.** A volunteer who doesn't run Home Assistant should still be
   able to contribute. Making HA optional means the publisher container is the
   only required piece, and the HA integration becomes a nice-to-have for people
   who happen to have it.

The practical implementation is unglamorous: ESPHome speaks its native API to
Home Assistant *and* publishes the same sensors to MQTT. Two subscribers, one
publisher, no coupling.

## Component responsibilities

### Station (on the balcony)

Everything that must happen close to the microphone happens here.

- Continuous I2S capture at 48 kHz; A-weighting via SOS filters; LAeq / LAmax /
  LAmin computed **on-device** over 1 s, 5 min, 30 min and 60 min windows.
- PM2.5 / PM10 every 5 minutes, with the laser duty-cycled ~30 s per reading so
  it survives the dust it exists to measure.
- Vibration: accelerometer sampled at 10 Hz, reduced on-device to a
  sliding-window relative vibration index in milli-g.
- Optional octave-band levels (63 / 125 / 250 / 500 / 1k / 2k / 4k / 8k Hz) from
  the same microphone — machinery rumble versus cutting whine, no extra hardware.

**What the station never does:** store or transmit audio, resolve time zones,
compute correlations, or talk to the public internet. It emits numbers onto the
LAN and stops.

The device design, BOM and firmware plan live in
[esp32-porch-decibel-monitor](https://github.com/danielrosehill/esp32-porch-decibel-monitor).

### Publisher container (on the owner's server)

A small, boring, restartable service. Five jobs:

| # | Job | Notes |
|---|---|---|
| ① | **Buffer** | Subscribe to MQTT, write every reading to a local time-series store (SQLite or TimescaleDB is plenty at this volume) |
| ② | **Validate & calibrate** | Range checks, stuck-sensor detection, apply the calibration offset recorded in the station's `about` record. Flag rather than silently drop |
| ③ | **Aggregate** | Roll 1 s and 5 min windows up into the hourly/daily products the API serves, including percentiles (L10, L50, L90) which the station does not compute |
| ④ | **Publish** | `POST /api/v1/ingest/{station_id}/readings` on an interval — every 5 min for latest values, hourly for aggregates |
| ⑤ | **Survive outages** | Retry queue with exponential backoff; on reconnection, backfill everything the server hasn't acknowledged. The local store is the source of truth, the API is a mirror |

**Why aggregate here rather than server-side?** Two reasons. It keeps the ingest
payload small enough to be uninteresting to run over a cheap connection, and it
means the server never needs the raw 1 s stream to produce its published
products — so a station owner can choose to publish only aggregates and withhold
full-resolution data if they prefer. Server-side recomputation stays possible as
a cross-check, but is not on the critical path.

### Public API (noisycity.org)

Read-mostly, cacheable, and deliberately dull.

- **Storage:** a time-series table plus a stations table. At one station
  reporting 5-minute aggregates this is trivially small — a single Postgres
  instance would serve hundreds of stations without tuning.
- **Auth:** none for reads. Bearer token per station for ingest.
- **Caching:** `Cache-Control` and `ETag` on everything. `latest` gets a short
  TTL matching the publish interval; historical windows are effectively
  immutable and can be cached hard.
- **CORS:** open. A browser dashboard on someone else's domain is exactly the
  use case.
- **No accounts, no rate-limit keys, no signup for reads.** The moment a
  consumer needs an API key to read public environmental data, most of the
  intended audience stops.

Detail in [api.md](api.md).

## Data flow timings

| Stage | Cadence | Latency budget |
|---|---|---|
| Station → MQTT (live LAeq) | 1 s, throttled | — |
| Station → MQTT (windowed aggregates) | 5 / 30 / 60 min | — |
| Station → MQTT (PM) | 5 min | — |
| Station → MQTT (vibration index) | 10 s | — |
| Publisher → API, latest values | every 5 min | ≤ 10 min end-to-end |
| Publisher → API, hourly aggregates | hourly, ~2 min past the hour | ≤ 15 min |
| Publisher → API, correlations | hourly | ≤ 1 h |
| Backfill after outage | on reconnect, batched | best effort |

"Latest" is therefore up to ~10 minutes stale, and the API says so explicitly in
every response. Real-time noise data would need a fundamentally different (and
more expensive) transport for no benefit to any consumer identified in
[concept.md](concept.md).

## Deployment shapes

The design should tolerate all three of these without schema changes:

1. **Single station, self-hosted end to end** — the case actually being planned.
   Publisher container and public API both on the owner's server, behind a
   Cloudflare tunnel.
2. **Several stations, one shared API** — the interesting case. Each owner runs
   their own publisher and holds their own ingest token; the API operator never
   touches anyone's LAN.
3. **No public API at all** — the publisher container points at
   Sensor.Community's ingest endpoint or an OGC SensorThings service instead.
   This is the fallback if running a service turns out to be a bad idea, and it
   is one of the reasons the vocabulary in [data-model.md](data-model.md) is
   deliberately mappable onto both.

## What is *not* in the architecture

- **A message queue between publisher and API.** At this volume, HTTP POST with
  a retry queue is sufficient and has one fewer thing to operate.
- **Server-side alerting.** Threshold alerts belong in the station owner's Home
  Assistant, where they can ring a phone. The API exposes `/events` so others
  can build their own; it doesn't try to be a notification service.
- **A user-facing web app.** A map and a chart are obviously desirable, but they
  are a consumer of this API, not part of it. Designing the API first is the
  point.
- **Any inference about *who* caused a reading.** The API describes a place, not
  an actor.
