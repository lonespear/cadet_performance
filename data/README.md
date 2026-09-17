# Data

**This repository contains no real study data.**

The study data (West Point cadets, Fall 2024, collected with USARIEM) are
human-subjects research records and are held by the study team under the
study's data-use restrictions. They are not distributed here or on request
through GitHub.

| Path | What it is | Contains real data? |
|---|---|---|
| `schema.csv` | Per-column aggregate summary: type, missing rate, rounded mean/SD, rounded 5th–95th percentile band, numeric code sets | No. Aggregates only |
| `synthetic/sleep.csv`, `synthetic/demog.csv` | Simulated data with the study's column layout | **No. Fully synthetic** |

## How the synthetic data are made

`R/make_synthetic.R` reads `schema.csv` and simulates each column
independently. Consequences worth knowing before you use it:

- **Correlations between predictors are not preserved.** Every predictor is
  drawn on its own, so the synthetic data cannot reproduce the paper's
  findings and should not be analysed as if it could.
- **The outcomes carry a planted signal** on predictors chosen arbitrarily
  (not the study's findings). Academic score is driven by
  `night_sleep_efficiency_mean` (+) and `total_day_activity_minutes_mean` (−),
  physical score by `active_minutes_mean` (+), and military score is pure
  noise. Running `R/analysis.R` on the synthetic data is therefore a
  recovery test: the pipeline should find those predictors and a null
  military model.
- IDs are fabricated, and free-text columns (e.g. `sport`) use placeholder
  labels such as `category_07`.

## For study team members

With the restricted files in a local directory:

```bash
CADET_DATA_DIR=/path/to/restricted Rscript tools/extract_schema.R   # refresh schema.csv
Rscript R/make_synthetic.R                                          # regenerate synthetic data
CADET_DATA_DIR=/path/to/restricted Rscript tools/check_no_leak.R    # must pass before committing
CADET_DATA_DIR=/path/to/restricted Rscript R/analysis.R             # reproduce the paper
```

`.gitignore` blocks every CSV outside `data/synthetic/`, all `.rds`/`.RData`
model objects (they embed the training rows), R history, and `figures/`
(residual plots show one point per participant).
