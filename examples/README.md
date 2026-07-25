# Example payloads

Realistic responses for every endpoint in [`../spec/openapi.yaml`](../spec/openapi.yaml).
The fastest way to understand the design is to read `station-about.json` and
`summary-hourly.json` in that order.

All values are **invented but plausible** for a balcony station ~40 m from an
active excavation site in Jerusalem in summer. They are not measurements. No
station exists yet.

| File | Endpoint |
|---|---|
| [service-about.json](service-about.json) | `GET /about` |
| [parameters.json](parameters.json) | `GET /parameters` |
| [stations-list.json](stations-list.json) | `GET /stations` |
| [station-about.json](station-about.json) | `GET /stations/{id}/about` — the provenance dossier |
| [readings-latest.json](readings-latest.json) | `GET /stations/{id}/readings/latest` |
| [readings-timeseries.json](readings-timeseries.json) | `GET /stations/{id}/readings` |
| [summary-hourly.json](summary-hourly.json) | `GET /stations/{id}/summary/hourly` |
| [summary-daily.json](summary-daily.json) | `GET /stations/{id}/summary/daily` |
| [correlations.json](correlations.json) | `GET /stations/{id}/correlations` |
| [events.json](events.json) | `GET /stations/{id}/events` |
| [ingest-batch.json](ingest-batch.json) | `POST /ingest/{id}/readings` request body |
| [permit.json](permit.json) | `GET /permits` — **proposed, not implementable today** |

Photograph URLs under `https://noisycity.org/media/...` are placeholders and do
not resolve.
