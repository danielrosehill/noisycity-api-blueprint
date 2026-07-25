# Landscape: what already exists

**Researched 2026-07-25.** Statuses are as reported by each project's own site
or literature on that date. Where a project's current activity level could not
be verified from primary sources, that is said explicitly rather than guessed.

## The short answer

For **air quality**, a volunteer has a well-trodden path: build a documented
node, register it, push data, and it appears in a public API that others already
consume. Sensor.Community and OpenAQ between them have solved discovery,
ingest, and downstream access.

For **weather**, the path is even shorter — several commercial and volunteer
networks accept personal weather station data with a few clicks.

For **urban noise**, there is no equivalent that is simultaneously (a) open,
(b) accepting fixed-station data, (c) actively maintained, and (d) offering a
documented public read API. The pieces exist, distributed across projects that
each solve part of it. The gap this repo describes is real but narrow: it is
mostly a **schema and provenance gap**, not an absence of prior art.

## Noise projects

### Sensor.Community + DNMS — *the closest thing to what's needed*

**Status:** active. The nearest existing answer, and the reason this project
should probably contribute upstream rather than compete.

Sensor.Community (formerly Luftdaten, out of OK Lab Stuttgart) is a large
volunteer sensor network, best known for particulate matter but which also
carries **noise** via DNMS — the Digital Noise Measurement Sensor, an
open-source design by Helmut Bitter.

- **Hardware:** Teensy 4.0 (for the DSP) paired with a NodeMCU/ESP8266 (for
  networking). V3 adds 1/3-octave analysis from 20 Hz–20 kHz; V4 adds a second,
  independently configurable measurement interval; firmware v5 adds Z-weighted
  values (LZeq, LZmin, LZmax and Z third-octave).
- **Ingest keys:** `noise_LAeq`, `noise_LA_min`, `noise_LA_max`, posted with
  `X-Sensor` and `X-Pin` headers; DNMS uses pin 15. *(Confirmed from the
  Sensor.Community forum and build docs; not verified against a live POST.)*
- **Registration:** at `devices.sensor.community`. Coordinates entered at
  registration are **rounded for privacy** — the same choice made in
  [data-model.md](data-model.md).

**Where it doesn't close the gap:**

1. **The 1/3-octave data doesn't go to Sensor.Community.** It is available on
   the NodeMCU's local web page or can be pushed to your own InfluxDB. The
   frequency information — precisely what distinguishes machinery rumble from
   cutting — stops at the LAN.
2. **V4's second measurement interval also goes elsewhere**, to "other APIs such
   as InfluxDB", not upstream. There is a recurring pattern here: the richest
   data the sensor produces has no public home.
3. **No vibration, and no cross-parameter products.** PM and noise coexist on
   the network but are not related to each other.
4. **Registering PM + temp/humidity + DNMS on one node isn't possible through
   the web form** — it requires emailing `tech@sensor.community`. A small thing,
   but exactly the friction that stops a marginal volunteer.
5. **Provenance is thin.** Node type and rounded coordinates, but no structured
   siting, orientation, mounting, calibration record or photographs.
6. **Pushing noise data from a non-standard client is under-documented.** A
   forum user attempting to POST over NB-IoT got PM and temperature working but
   could not determine the correct noise variable names, trying
   `DMNS_noise_LA_max` and `noise_LA_max`.

**Takeaway:** the ingest network exists. What's missing is the provenance layer
and the derived products. That is a much smaller thing to build, and a much
better thing to contribute.

### NoiseCapture / OnoMap / Noise-Planet

**Status:** active, and the most institutionally serious of the open projects.

An Android app from Université Gustave Eiffel (UMRAE) and CNRS (Lab-STICC),
recording LAeq each second and contributing anonymised results to community
noise maps. Awarded the French research ministry's Open Science Prize for Open
Source Research Software in the "Community" category in November 2023, with
contributions from more than 175 countries.

The infrastructure half — **OnoMap** ("Open noise Map") — is a proper spatial
data infrastructure: PostGIS storage, GeoServer serving OGC-standard WMS and
WFS, H2GIS/OrbisGIS for WPS processing, GeoNetwork for the metadata catalogue.
Raw data are released under the Open Database License. No audio is recorded.

**Why it doesn't cover this use case:** it is fundamentally **participatory and
mobile** — a person walking around with a phone. Its data model is built around
short, geolocated, uncalibrated tracks, not a fixed station producing a
continuous multi-year series from a known height and orientation. Programmatic
access is via WMS/WFS, which is excellent for mapping and awkward for "give me
this station's hourly LAeq as JSON". Extraction from the map interface is
time-limited to a few minutes, so you are expected to zoom to a small area.

**Worth stealing:** the OGC-standards-first posture, and the licensing model.

### SONYC — Sounds of New York City

**Status:** the funded project ran roughly 2016–2022; retrospectives published
2023. Not a network a volunteer can join.

An NYU-led acoustic sensor network across New York, with machine listening to
classify noise sources, run in collaboration with the NYC Department of
Environmental Protection. The volunteer pathway was **annotation, not
deployment** — citizen scientists tagged audio clips on Zooniverse across 23
sound classes, three annotators per clip, producing the SONYC-UST dataset.

**Relevance:** it is the most rigorous demonstration that dense urban acoustic
monitoring produces actionable data, and its data is openly published. It is
also a demonstration of the failure mode this repo is reacting to: a research
deployment with real infrastructure, whose infrastructure ends with the grant.
It never became something a resident could plug into.

### Hush City

**Status:** active as a citizen-science app; research-project shape.

An app (Antonella Radicchi, TU Berlin) for crowdsourcing and assessing
*"everyday quiet areas"* — the inverse framing, mapping quiet rather than noise,
explicitly in support of the END's quiet-area provisions. Launched with a Berlin
pilot in 2017, now in five languages, with data open via the Hush City Map.
Cited in an EC Joint Research Centre technical report on citizen-generated data
affecting public policy, and in the WHO/UN-Habitat urban planning sourcebook.

**Relevance:** the strongest evidence that citizen noise data *can* reach
policy documents. Its own docs are candid that smartphone-measured levels "may
not be entirely accurate depending on the smartphone used, weather and other
factors" — which is exactly the argument for fixed, calibrated stations.

### Sons al Balcó (Catalonia)

**Status:** campaign-based; 2020 and 2021 campaigns completed.

La Salle–URL with ISGlobal. Citizens uploaded ~30-second videos and answered
soundscape questionnaires: 365 videos in 2020, 237 in 2021. A CNN was trained to
classify simultaneous acoustic events, with event-based macro F1 above 50% for
the most prevalent sources.

**Most relevant finding:** the project explicitly proposes combining citizen
campaign data with objective levels from **public IoT wireless acoustic sensor
networks** — i.e. the hybrid model of calibrated fixed stations plus
participatory context. That is the direction this repo's design assumes.

### NoiseTube

**Status:** believed dormant. *(Not verified from a primary source on
2026-07-25; treat as unconfirmed.)* An early (VUB Brussels) participatory
smartphone noise-mapping project, frequently cited as the origin of the field
and equally frequently cited in the past tense.

### Smart Citizen (Barcelona / Fab Lab)

**Status:** active.

Fully open-source environmental monitoring covering PM, CO, NO₂, **noise level**,
temperature, humidity and light on the Urban Sensor Board. A genuine
"buy-a-kit-and-contribute" path, and the closest thing to an off-the-shelf
multi-parameter citizen station.

**Where it falls short here:** noise is one channel among many rather than the
focus — a broadband level, not the LAeq/LAmax/L90/octave-band family that
construction monitoring needs, and without the calibration and siting rigour a
noise complaint requires.

### Grassroots deployments worth knowing about

- **Schiphol (Amsterdam) neighbours:** ~25 volunteers deployed ~25 rooftop
  microphones at roughly €200 each to document aircraft noise. Proof that
  neighbourhood-scale volunteer arrays are achievable without institutional
  backing — and that people will fund them when the nuisance is bad enough.
- **LoRaWAN sound kits:** Marcel Meek's ESP32 + I2S LoRa sound kit; Bas van
  Drunen's LoRaWAN PM/sound sensor; the Waag Society kit; plus a Java bridge
  forwarding noise values from The Things Network into Sensor.Community. Useful
  for a battery/no-Wi-Fi variant, which this design does not currently need.

## Air quality and weather — the comparison that makes the point

| | Noise | Air quality | Weather |
|---|---|---|---|
| Turnkey volunteer network | Partial (Sensor.Community/DNMS) | **Yes** (Sensor.Community, PurpleAir) | **Yes** (WU, Netatmo, WOW) |
| Documented public read API | Partial | **Yes** (OpenAQ v3, Sensor.Community) | **Yes** |
| Standard parameter vocabulary | Weak | **Yes** (PM2.5, PM10, NO₂…) | **Yes** |
| Structured station provenance | **No** | Weak | Moderate |
| Derived/aggregated products served | **No** | **Yes** (hourly/daily/yearly rollups) | **Yes** |
| Cross-parameter correlation | **No** | **No** | n/a |

The right-hand columns are what this repo is trying to give the left-hand one.

## API precedents borrowed from

### OpenAQ v3 — the closest model for the read API

- Resource hierarchy **locations → sensors → measurements**, mirrored here as
  stations → datastreams → readings.
- Rollups as **first-class resources** (`measurements`, `hours`, `days`,
  `years`) rather than a query parameter — the same reasoning behind separating
  `/readings` from `/summary`. OpenAQ's own docs warn that aggregating on the
  fly from raw measurements can time out (HTTP 408), which is a good argument
  for materialising aggregates at publish time.
- `bbox=minLon,minLat,maxLon,maxLat` geospatial filtering — adopted verbatim.
- A documented **caveat on `latest`**: it is the last measurement in the series,
  not the most recently ingested, and out-of-order upstream reporting means
  polling `latest` doesn't guarantee complete coverage. This repo's explicit
  `staleness` block and `backfilled` flag are a direct response.
- **Not adopted:** OpenAQ requires an `X-API-Key` header. Reads here are
  key-free — see the rationale in [api.md](api.md).

### OGC SensorThings API Part 1: Sensing

Eight entities — `Thing`, `Locations`, `HistoricalLocations`, `Datastream`,
`ObservedProperty`, `Sensor`, `Observation`, `FeatureOfInterest` — built on the
ISO/OGC Observations & Measurements model (ISO 19156:2011), with an OData query
interface (`$filter`, `$expand`, `$select`, `$orderby`, `$top`, `$skip`,
`$count`).

**Adopted:** the entity names and relationships, so that a SensorThings adapter
is mechanical rather than interpretive. `HistoricalLocations` is the precedent
for versioning `about` documents.

**Not adopted:** the OData query surface. It is powerful, and it is a
significant barrier for the "journalist with curl" consumer this design
prioritises. If a SensorThings-compliant façade is wanted later it can sit in
front of the same store.

Worth noting that SensorThings has a known gap this project also hits:
**no concept of entity ownership**. The HydroServer implementation had to add
`Organization`, `Person` and `ThingAssociation` entities to support multi-user
management. A volunteer network needs the same, which is why `operator` is a
first-class field on `Station`.

### Sensor.Community ingest

The `noise_LAeq` / `noise_LA_min` / `noise_LA_max` naming shape, adopted so that
mapping is trivial. Note the trap in their PM keys: **`P1` is PM10 and `P2` is
PM2.5** — the numbers run opposite to the particle sizes. Any adapter must be
tested against a real payload.

## Regulatory and measurement context

### International

- **WHO Environmental Noise Guidelines for the European Region (October 2018)** —
  the first full update to the 1999 community noise guidelines. Road traffic
  below **53 dB L<sub>den</sub>** and **45 dB L<sub>night</sub>**; rail 54 dB
  L<sub>den</sub>; aircraft below 45 dB L<sub>den</sub> / 40 dB L<sub>night</sub>.
  Levels correspond to roughly 10% prevalence of high annoyance.
  **Construction noise is not covered** — the 2018 guidelines address road,
  rail, aircraft, wind turbine and leisure noise only. That absence is itself
  part of the problem this project is about.
- **EU Environmental Noise Directive 2002/49/EC (END)** — five-yearly strategic
  noise maps and action plans using L<sub>den</sub> and L<sub>night</sub>, for
  major roads, railways, airports and agglomerations. Reporting thresholds of
  55 dB L<sub>den</sub> / 50 dB L<sub>night</sub> are *above* the WHO
  recommendations. The END sets no limit values and does not require member
  states to introduce any.
- **Vibration:** DIN 4150-3 and BS 7385-2 both assess building damage risk via
  **peak particle velocity (PPV, mm/s)** measured on three orthogonal axes at
  the building base, with frequency-dependent guide values. Commonly cited
  ranges: industrial/commercial 20–50 mm/s, residential 5–20 mm/s, sensitive or
  historic structures 3–10 mm/s. BS 5228-2 covers construction and demolition
  specifically, and notes that PPV is preferred over VDV for construction
  because it is more routinely measurable. **This matters here only as a
  warning:** a $3 accelerometer produces nothing comparable to these numbers,
  which is why [data-model.md](data-model.md) keeps `vib_index` and `vib_ppv`
  strictly apart.

### Israel

- **Abatement of Nuisances Regulations (Unreasonable Noise), 1990** — the
  primary instrument. Prescribes allowable equivalent continuous noise levels by
  occupancy, time of day and exposure duration, plus measurement requirements.
  Measurement is **inside the room with windows open**, with penalties for tonal
  and "offensive" noise. Day is defined as 07:00–19:00, night as 22:00–07:00.
- **Abatement of Noise Regulations – Noise Prevention (1992)** — the companion
  covering what counts as an annoyance for particular sources and when they may
  be operated.
- **Noise from Construction Equipment (1979)** — an *emission* standard: maximum
  allowable LAeq from construction equipment at 15 m not to exceed 80 dBA.
- **Jerusalem Municipality By-Law (Prevention of Noise)** — local additions on
  top of the national framework.
- **Night guideline for construction (22:00–07:00):** disturbance is deemed to
  occur where construction plus background exceeds the Background Noise Level
  + 5 dB — but, as the ACOUSTICS 2019 paper *"Noise in A Big City — Is Jerusalem
  Different?"* observes, **the Background Noise Level is not clearly defined**.
  A regulation that hinges on an undefined quantity is a regulation that is hard
  to enforce and easy to dispute. This is a direct argument for publishing
  `noise_la90` — a measured background floor — as a first-class parameter.
- **Enforcement:** shared between the Ministry of Environmental Protection, the
  Israel Police and local authorities, via municipal by-laws, business licensing
  conditions and municipal enforcement. A **2024 State Comptroller report** on
  noise nuisances in the urban space found audited authorities handling
  complaints about renovation and construction noise, air conditioning and loud
  music — and found that **some authorities had not accredited any inspectors at
  all**, undermining their capacity to enforce.
- **Public salience:** in an Environmental Protection Service survey cited in
  the *Israel Law Review*, **52.5%** of Israelis named noise as the major
  deficiency of their environment, against 3.7% naming air quality or odour.
  Noise is the environmental complaint Israelis care most about and the one with
  the least data behind it.
- **No END-equivalent strategic noise mapping.** Israel is not an EU member and
  no national strategic noise map under END methodology was found. The Ministry
  runs a *"Quiet Cities"* programme and, with the National Digital Israel
  Initiative, has piloted small noise detectors for continuous collection and
  real-time warnings in **Kfar Saba, Petah Tikva, Rishon LeZion and Lod** —
  intended to produce city-scale noise maps from measurement rather than
  END-style calculation. *(No Jerusalem deployment found. Confirmed absent from
  the sources reviewed; not confirmed absent in fact.)*

**The gap in one sentence:** Israel has a measurement-based municipal noise
monitoring pilot in four cities, none of them Jerusalem, and no public API for
any of it.

## Conclusions for this project

1. **Don't build a competing network.** Sensor.Community already has ingest,
   registration and a volunteer base. The realistic contribution is the
   provenance schema and the derived products.
2. **The provenance gap is the real gap.** Every project surveyed has either
   good instruments and thin metadata, or good metadata and no instruments. A
   structured, mandatory `/about` is the cheapest genuinely novel thing here.
3. **Derived products are the second gap.** Nobody publishes hourly LAeq with
   coverage, L90 background floors, or cross-parameter correlations. These are
   what non-specialist consumers actually want.
4. **Construction noise is specifically neglected.** The WHO guidelines omit it,
   the END omits it, and citizen projects focus on traffic, aircraft and
   nightlife. A construction-phase dataset with full provenance is genuinely
   scarce.
5. **Jerusalem is uncovered.** Not in the Ministry's four-city detector pilot,
   with a municipal by-law that adds requirements but no published measurement.
6. **Fixed and calibrated beats participatory and mobile** for this question.
   Every smartphone project surveyed carries the same caveat about uncalibrated
   microphones and device variation.

## Sources

Citizen noise projects —
[Sensor.Community DNMS build guide](https://sensor.community/en/sensors/dnms/) ·
[hbitter/DNMS](https://github.com/hbitter/DNMS) ·
[Push DNMS data to sensor.community (forum)](https://forum.sensor.community/t/push-dnms-data-to-sensor-community/1510) ·
[opendata-stuttgart/sensor.community](https://github.com/opendata-stuttgart/sensor.community) ·
[Noise-Planet project](https://noise-planet.org/project.html) ·
[NoiseCapture on GitHub](https://github.com/Universite-Gustave-Eiffel/NoiseCapture) ·
[OnoMap community map](http://onomap.noise-planet.org/) ·
[SONYC](https://wp.nyu.edu/sonyc/) ·
[SONYC-UST dataset](https://zenodo.org/records/3966543) ·
[The life of a New York City noise sensor network](https://arxiv.org/pdf/1903.03195) ·
[Hush City Lab](https://opensourcesoundscapes.org/hush-city/) ·
[Hush City on SciStarter](https://scistarter.org/hush-city) ·
[Hush City retrospective (BCU open access)](https://www.open-access.bcu.ac.uk/13606/) ·
[Sons al Balcó](https://www.salleurl.edu/en/research/project/sons-al-balco) ·
[Sons al Balcó acoustic event classification](https://doi.org/10.3390/ijerph20043683) ·
[Smart Citizen Kit and Station](https://www.sciencedirect.com/science/article/pii/S2468067219300203) ·
[Not just noise monitoring: rethinking citizen sensing](https://www.tandfonline.com/doi/full/10.1080/09640568.2019.1598852)

API and data standards —
[OpenAQ API docs](https://docs.openaq.org/) ·
[OpenAQ locations resource](https://docs.openaq.org/resources/locations) ·
[OpenAQ measurements resource](https://docs.openaq.org/resources/measurements) ·
[OGC SensorThings API Part 1: Sensing v1.1](https://docs.ogc.org/is/18-088/18-088.html) ·
[OGC API workshop — SensorThings](https://ogcapi-workshop.ogc.org/api-deep-dive/sensorthings/) ·
[Adapting SensorThings for environmental sensors (HydroServer)](https://www.sciencedirect.com/science/article/pii/S1364815224003025)

Standards and regulation —
[WHO Environmental Noise Guidelines summary](https://www.wbm.co.uk/wp-content/uploads/2018/11/WBM-WHO-2018-Summary-Nov-2018.pdf) ·
[WHO compendium chapter 11: environmental noise](https://cdn.who.int/media/docs/default-source/who-compendium-on-health-and-environment/who_compendium_noise_01042022.pdf) ·
[Environmental Noise Directive 2002/49/EC](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX:32002L0049) ·
[EEA: exposure of Europe's population to noise](https://www.eea.europa.eu/en/analysis/indicators/exposure-of-europe-population-to-noise) ·
[DIN 4150-3 vibration limits explained](https://micromega-dynamics.com/din-4150-3-vibration-limits-buildings/) ·
[Vibration limits for construction sites (Sonitus)](https://www.sonitussystems.com/insights/vibration-limits-for-construction-sites/)

Israel —
[Noise in A Big City — Is Jerusalem Different? (ACOUSTICS 2019)](https://acoustics.asn.au/conference_proceedings/AAS2019/papers/p61.pdf) ·
[State Comptroller 2024: Addressing Noise Nuisances in the Urban Space](https://library.mevaker.gov.il/sites/DigitalLibrary/Documents/2024/Shilton/EN/2024-Shilton-402-Noise-EN.pdf) ·
[Measuring Noise: Reaching an Optimal Judicial Policy (Israel Law Review)](https://cambridge.org/core/journals/israel-law-review/article/measuring-noise-reaching-an-optimal-judicial-policy/D9FA1A7E49B8E4251C80929D52341490) ·
[Israel's noise pollution upsets animals as much as people (JPost)](https://www.jpost.com/environment-and-climate-change/article-892124)
