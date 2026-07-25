# Metrics and standards

What the numbers in this API actually mean, and where the definitions come from.
Written for someone who can read an API spec but has never had to care about
acoustics.

## Noise

### Why dB(A) and not dB

A decibel on its own is a ratio, not a level. Sound pressure level is quoted
relative to 20 µPa (roughly the threshold of human hearing), which is why every
response carries `"reference": "20 µPa"`.

The **A-weighting** is a frequency filter that approximates the ear's reduced
sensitivity at low and very high frequencies. It is the near-universal default
for environmental noise and the basis for essentially every regulatory limit.

The important consequence for **construction** monitoring: A-weighting
deliberately discounts the low frequencies, and heavy plant — excavators,
generators, rock drills — puts a great deal of its energy exactly there. A
reading that seems modest in dB(A) can still be the low-frequency rumble that
makes a flat unliveable. Two mitigations in this design:

- **Octave-band levels** (`noise_laeq_oct_63` … `oct_8000`) let a consumer see
  where the energy actually sits.
- **`vib_index`** captures the component that is felt rather than heard.

C-weighting is flatter at low frequencies, which is why `noise_lapeak` is
specified as dB(C).

### The level family

| Metric | What it answers |
|---|---|
| **LAeq** | "What was the average energy over this window?" The single most-used environmental noise metric. Energy-averaged, not arithmetic-averaged — a 90 dB minute dominates an hour of 55 dB |
| **LAmax** | "What was the loudest moment?" Max of 1 s blocks — not true peak |
| **LAmin** | "What was the quietest moment?" |
| **LApeak** | True instantaneous peak pressure, C-weighted. For impulsive events (a dropped skip, a hammer strike) |
| **LA10** | Exceeded 10% of the time — "the loud bits". Traditional traffic-noise indicator |
| **LA50** | Median |
| **LA90** | Exceeded 90% of the time — **the background floor** |

**LAeq is energy-averaged, and this trips people up constantly.** Averaging
decibels arithmetically is wrong. LAeq over a window is:

```
LAeq = 10 · log₁₀( (1/T) · Σ 10^(Lᵢ/10) · tᵢ )
```

Two hours, one at 60 dB(A) and one at 80 dB(A), give an LAeq of about **77
dB(A)** — not 70. Any consumer re-aggregating this API's data must do the same,
which is a large part of why the aggregates are published rather than left to
the client.

### Why LA90 matters here specifically

For construction monitoring, the **background floor** is often more diagnostic
than the average. An hour whose quietest moment was 52 dB(A) is an hour in which
the site never fell silent. That is invisible in LAeq, which a few loud events
can dominate while long quiet stretches pull it back down.

It also connects directly to Israeli regulation. The night-hours guideline
(22:00–07:00) deems disturbance to occur where construction plus background
exceeds the **Background Noise Level + 5 dB** — but as the ACOUSTICS 2019
Jerusalem paper points out, the Background Noise Level is not clearly defined in
the regulation. A continuously measured LA90 is the most defensible operational
answer to "what is the background here?", and publishing it is a small
contribution to a real ambiguity.

### Lden and Lnight

The EU/WHO long-term indicators, computed over 24 h:

```
Lden = 10 · log₁₀( (1/24) · [ 12·10^(Lday/10) + 4·10^((Leve+5)/10) + 8·10^((Lnight+10)/10) ] )
```

- **Lday** — LAeq over 07:00–19:00
- **Levening** — LAeq over 19:00–23:00, **+5 dB penalty**
- **Lnight** — LAeq over 23:00–07:00, **+10 dB penalty**

The penalties encode that the same physical level is more harmful at night.

**WHO 2018 recommended levels:** road traffic below 53 dB Lden and 45 dB Lnight;
rail 54 dB Lden; aircraft below 45 dB Lden and 40 dB Lnight. These correspond to
roughly 10% prevalence of high annoyance among exposed residents.

**Two caveats this API states rather than hides:**

1. WHO's values are **long-term annual averages**, and this API computes Lden
   over single days. A daily Lden is a useful shape, not a WHO-comparable
   figure. Responses label it as such.
2. **The WHO 2018 guidelines do not cover construction noise at all** — they
   address road, rail, aircraft, wind turbine and leisure noise only. Comparing
   a construction-adjacent Lden to the 53 dB road-traffic figure is a rhetorical
   move, not a regulatory one, and should be presented that way.

Note also that Israeli regulation defines day as **07:00–19:00** and night as
**22:00–07:00**, which does *not* match the EU Lden convention (evening
19:00–23:00, night 23:00–07:00). The API computes both and labels which
convention each figure uses. Silently mixing them would be the single easiest
way to produce a confidently wrong number.

### Measurement position — the mismatch worth naming

Israeli regulations specify measurement **inside the affected room with the
window open**. This station measures **outdoors, on a balcony**. A façade
measurement typically reads several dB higher than the corresponding indoor
level, and the difference depends on the window, the room and the geometry.

**Citizen outdoor data is therefore not directly comparable to the Israeli
regulatory threshold**, and this repo does not pretend otherwise. What outdoor
data is good for: continuity, timing, trend, correlation, and establishing that
a formal indoor measurement is worth someone's time.

### Relevant standards

| Standard | Relevance |
|---|---|
| **ISO 1996-1 / 1996-2** | Description, measurement and assessment of environmental noise. The source of the metric definitions |
| **IEC 61672-1** | Sound level meters — defines Class 1 and Class 2 tolerances and the A/C weighting curves |
| **EU END 2002/49/EC** | Lden/Lnight as the strategic indicators |
| **Israel: Unreasonable Noise Regs 1990** | Levels by occupancy and time; measurement method; day 07:00–19:00, night 22:00–07:00 |
| **Israel: Construction Equipment, 1979** | Emission standard — max LAeq at 15 m not to exceed 80 dBA |

**Instrument class matters and this station has none.** IEC 61672-1 defines
Class 1 (±1.1 dB in the relevant range) and Class 2 (±1.4 dB), with formal
verification requirements. A calibrated MEMS station targets roughly **±2–3 dB**
and is not a Class 2 instrument in the legal sense — it is *class-2-equivalent
at best*, on a good day, immediately after calibration. Every API response says
so.

## Particulates

| Parameter | Meaning |
|---|---|
| `pm1` | ≤ 1 µm |
| `pm2_5` | ≤ 2.5 µm — combustion, deep lung penetration |
| `pm10` | ≤ 10 µm — **construction, demolition, crushing, road dust** |

Units are µg/m³ throughout.

For a construction site, **PM10 is the primary channel**. Mechanically generated
dust — excavation, drilling, cutting, sweeping, vehicle movement over spoil —
skews coarse. A site can produce a dramatic PM10 signal with a barely moved
PM2.5, and that ratio is itself diagnostic: a high PM10/PM2.5 ratio points to
mechanical dust rather than combustion or regional haze.

**Known limitations, published as flags rather than buried:**

- Laser-scatter sensors **over-read in fog and at high humidity**, because
  droplets scatter light like particles. Readings above ~85% RH carry
  `humidity_suspect`. Humidity is taken from a nearby public station rather than
  measured on the box.
- The SDS011 specifically is known to **under-read at low PM2.5**. Fine for
  trend, not for absolute compliance.
- No reference-grade co-location has been done, so PM is published as
  **trend-only with unquantified uncertainty**. That is stated in the
  station's `about` calibration block rather than left to be discovered.

## Vibration — read this before using `vib_index`

This is the parameter most likely to be misread, so the API is deliberately
awkward about it.

### The quantity the standards use: PPV

**Peak particle velocity**, in mm/s, measured on three orthogonal axes at the
base of a building. Both **DIN 4150-3** and **BS 7385-2** define
frequency-dependent guide values against PPV, because it correlates with the
dynamic stresses actually induced in building elements. **BS 5228-2** covers
construction and demolition specifically and prefers PPV over VDV precisely
because it is more routinely measurable.

Commonly cited guide ranges (indicative — the tabulated values are copyrighted
and frequency-dependent):

| Structure type | Approx. PPV range |
|---|---|
| Industrial / commercial | 20–50 mm/s |
| Residential | 5–20 mm/s |
| Sensitive or historic | 3–10 mm/s |

Cosmetic damage (plaster cracks) for unreinforced residential begins around
**15 mm/s at 4 Hz**, rising to ~50 mm/s at 40 Hz. Genuine structural damage
needs levels well above 100 mm/s — effectively unreachable by normal
construction activity.

### What this station actually produces

`vib_index`, in **milli-g**: a sliding-window mean deviation of total
acceleration from 1 g, from a ~$3 MEMS accelerometer rigidly mounted inside the
enclosure. It is a **relative** quantity. It has no calibration, no defined
frequency response, and no relationship to any published damage threshold.

**What it is genuinely good for:**

- *When* is drilling happening, at ten-second resolution
- *Roughly how hard*, compared with this same station yesterday
- Distinguishing site work from street noise — vibration and noise rising
  together points to mechanical work at the site; noise alone points to traffic

**What it must never be used for:** any statement about structural damage risk,
any comparison against DIN 4150-3 or BS 7385-2, or any comparison between two
different stations.

Hence the deliberate design choices:

1. `vib_index` (mg) and `vib_ppv` (mm/s) are **separate parameters** and never
   interconverted.
2. `vib_ppv` is simply **absent** from any station that cannot honestly produce
   it, rather than present with a caveat.
3. The `/correlations` response carries an explicit caveat that a
   noise–vibration correlation says nothing about damage risk.
4. Mounting rigidity is recorded in `/about`, because a foam-mounted
   accelerometer filters out exactly the signal of interest and its index is
   not comparable to a rigidly-mounted one.

## Uncertainty, end to end

| Source | Typical magnitude | Handling |
|---|---|---|
| MEMS mic part-to-part tolerance | ±1–2 dB | Per-unit calibration offset in `about` |
| Calibration transfer from a class-2 reference | ±1.4 dB or worse | Folded into `stated_uncertainty_db` |
| Acoustic vent insertion loss | 0.5–1 dB | Absorbed into the offset — calibration is done through the assembled enclosure, not on the bare mic |
| Balcony wall reflections | 0–3 dB, frequency-dependent | Documented in `siting`, not corrected |
| Microphone frequency response | flat ~100 Hz–10 kHz; ±3 dB ~60 Hz–15 kHz | Extreme octave bands labelled comparative-only |
| Temperature and ageing drift | unquantified | Six-monthly recalibration; `calibration_expired` flag past `next_due` |
| **Combined, realistic** | **±2–3 dB** | Published as `stated_uncertainty_db: 2.5` |

±2–3 dB is not a defect to be apologised for; it is the honest operating point
of the instrument, and it is entirely sufficient for every question in
[concept.md](concept.md) — timing, trend, correlation, and whether something
happened outside permitted hours. It is *not* sufficient to assert a regulatory
breach, and the API never implies that it is.

## The rule this document exists to enforce

**Every number this API publishes travels with its uncertainty, its measurement
convention, and its provenance.** Not in the documentation — in the response
body. A number that arrives without them will eventually be quoted without them.
