# Divergent Predictors of West Point Cadet Performance

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![R](https://img.shields.io/badge/R-4.3.0+-blue.svg)](https://www.r-project.org/)

**Authors:** Jonathan Day, Jim Pleuss, Cooper Shafer  
**Institution:** United States Military Academy, West Point  
**Date:** December 2025

## Overview

This repository contains code and manuscript materials for analyzing how physiological and behavioral factors predict cadet performance across three distinct domains: **academic, physical, and military excellence**. Using high-dimensional LASSO regression on 369 predictors from 238 cadets, we demonstrate that these performance pillars show strikingly divergent relationships with measurable factors.

**Key Findings:**
- **Academic performance** (R² = 0.27): Strongly predicted by cognitive clarity (POMS confusion) and cardiovascular fitness (ACFT run scores)
- **Physical performance** (R² = 0.19): Moderately predicted, primarily by body composition
- **Military performance** (R² = 0.39): Largely resistant to prediction via physiological metrics, suggesting leadership and character dimensions beyond quantifiable factors

## Data Availability

**No real study data are in this repository.** The study records are human-subjects
data held by the study team. The repository ships a **fully synthetic** dataset with
the same column layout so the full pipeline runs end to end; see
[`data/README.md`](data/README.md) for how it is built and what it can and cannot show.

## Repository Structure

```
.
├── README.md
├── R/
│   ├── analysis.R            # LASSO selection + OLS refit + diagnostics for all three outcomes
│   └── make_synthetic.R      # Builds data/synthetic/ from data/schema.csv
├── tools/
│   ├── extract_schema.R      # Study team only: aggregate schema from the restricted data
│   └── check_no_leak.R       # Study team only: proves synthetic rows share nothing with real ones
├── data/
│   ├── README.md             # Data availability and synthetic-data method
│   ├── schema.csv            # Aggregate column summaries (no row-level values)
│   └── synthetic/            # SYNTHETIC sleep.csv and demog.csv
├── setup.R                   # Installs required R packages
├── references.bib
└── figures/                  # Generated locally by R/analysis.R (not committed)
```

## Requirements

### Software
- R version 4.3.0 or higher
- LaTeX distribution (e.g., TeX Live, MiKTeX) for compiling manuscript

### R Packages
```r
install.packages(c(
  "tidyverse",    # Data manipulation
  "glmnet",       # LASSO regression
  "car",          # VIF calculations
  "cowplot",      # Publication-quality plots
  "gridExtra",    # Multi-panel figures
  "scales",       # Plot scaling
  "broom"         # Model tidying
))
```

## Usage

### Running the Analysis

```bash
Rscript setup.R          # install packages
Rscript R/analysis.R     # runs on data/synthetic/ by default
```

Figures are written to `figures/` as 300 DPI PNGs. Console output reports feature
counts, OLS summaries, VIFs, and Shapiro-Wilk tests for each outcome.

On the synthetic data the run is a **recovery test**: the planted predictors
described in `data/README.md` should be selected and the military model should be
null. Study team members reproduce the paper's results by pointing
`CADET_DATA_DIR` at the restricted files.

### Compiling the Manuscript

```bash
pdflatex manuscript.tex
biber manuscript
pdflatex manuscript.tex
pdflatex manuscript.tex
```

Or use your preferred LaTeX editor (Overleaf, TeXworks, etc.)

## Data Description

### Predictor Domains (369 total features)

| Domain | Count | % | Examples |
|--------|-------|---|----------|
| Device-based activity & sleep | 19 | 5.1% | Total activity, sleep efficiency, wake after sleep onset |
| Demographic & anthropometric | 8 | 2.2% | Age, sex, BMI, body fat percentage |
| Self-reported physical activity | 18 | 4.9% | Vigorous/moderate activity frequency, sitting time |
| Fitness test (ACFT) | 13 | 3.5% | 2-mile run, deadlift, power throw, push-ups, sprint-drag-carry |
| Psychosocial questionnaires | 18 | 4.9% | PSQI, PSS, POMS-2 (tension, depression, vigor, fatigue, confusion) |
| Dietary quality indices | 54 | 14.6% | HEI scores and component subscores |
| Food group intakes | 40 | 10.8% | Servings of fruits, vegetables, grains, protein sources |
| Nutrients & bioactive compounds | 164 | 44.4% | Macronutrients, fatty acids, vitamins, minerals, phytonutrients |
| Laboratory biomarkers | 15 | 4.1% | Vitamin D, immunoglobulin A, prealbumin |

### Outcome Variables

- **Academic Score:** Term GPA across all courses
- **Physical Score:** Army Combat Fitness Test (ACFT) total score
- **Military Score:** Military performance grade (leadership, bearing, discipline)

## Methods

### LASSO Regression

We employ LASSO (Least Absolute Shrinkage and Selection Operator) regression for feature selection in high-dimensional space (p = 369, n = 238):

$$\mathcal{L}(\beta) = \frac{1}{2n} || y - X\beta||^2 + \lambda||\beta||_1$$

- **Cross-validation:** 10-fold CV to select optimal λ
- **Regularization:** One-standard-error rule (λ₁ₛₑ) for parsimony
- **Standardization:** All features scaled to zero mean, unit variance
- **Post-selection:** OLS regression on selected features for inference

### Model Selection Strategy

1. Fit LASSO path across λ values
2. Select λ₁ₛₑ (most parsimonious model within 1 SE of minimum CV error)
3. Extract non-zero coefficients
4. Refit OLS on selected features
5. Conduct full diagnostic assessment

## Status of the inference

The results below were produced by selecting features with LASSO and then fitting OLS
to the **same** data. That reuse invalidates the p-values, confidence intervals, and
R² it reports: run the identical procedure on a pure-noise outcome and it returns
R² = 0.23 with every coefficient significant at p < 0.02. The military model, whose
selection step returns nothing at the standard penalty and falls back to the looser
one, is the most exposed to this.

`R/inference.R` replaces that procedure with three checks that do not reuse the
selection data:

1. **Sample splitting** - select on half the cadets, fit and test on the other half.
2. **Cross-validated R²** with selection inside each fold, so the fit is out-of-sample.
3. **A permutation null** - the same pipeline on shuffled outcomes, showing what this
   procedure produces from noise alone.

On the synthetic data (`results/inference_synthetic.csv`) it behaves as it should:

| Outcome | Features selected on the held-out half | Cross-validated R² | Permutation p |
|---|---|---|---|
| Academic (planted signal) | 2, both significant | 0.392 | 0.024 |
| Physical (planted signal) | 1, significant | 0.240 | 0.024 |
| Military (pure noise) | **0** | **-0.005** | 0.244 |

That last row is the point. The published procedure, run on the same noise, reports
R² = 0.23 with every coefficient at p < 0.02. The figures in "Key Results" below have
not yet been re-derived this way and should be treated as provisional until they are.

## Key Results

### Academic Performance (4 features, R² = 0.27)

| Feature | β | 95% CI | p |
|---------|---|--------|---|
| POMS-2 Confusion | -0.032 | [-0.045, -0.020] | <.001 |
| ACFT Run Point Score | 0.015 | [0.006, 0.023] | <.001 |
| HEI-2005 Oils Score | 0.043 | [0.010, 0.076] | .010 |
| Vigorous PA (min/day) | -0.003 | [-0.005, -0.002] | <.001 |

**Interpretation:** Academic success depends on cognitive clarity (low confusion) and moderate cardiovascular fitness. The negative coefficient on vigorous PA suggests time allocation trade-offs.

### Physical Performance (4 features, R² = 0.19)

| Feature | β | 95% CI | p |
|---------|---|--------|---|
| Body Fat Percentage | -0.024 | [-0.040, -0.008] | .004 |
| ACFT components | — | — | ns |

**Interpretation:** Body composition matters; ACFT components show measurement circularity.

### Military Performance (16 features, R² = 0.39)

- **λ₁ₛₑ resulted in null model** → used λₘᵢₙ for exploration
- **Systematic linearity violations** in residual diagnostics
- Suggests non-linear relationships or unmeasured factors (leadership, character, tactical reasoning)

## Practical Implications

### For Academic Support
- **Actionable interventions:** Stress management, sleep optimization, steady-state cardio
- **Evidence-based:** Clear predictive relationships enable targeted support

### For Physical Development
- **Body composition emphasis:** Consistent with Army fitness standards
- **Holistic fitness:** ACFT measures integrated capabilities

### For Military Development
- **Beyond physiological optimization:** Leadership requires mentorship, experiential learning
- **Character development:** Resists quantification through wearables and surveys
- **Resource allocation:** Invest in human judgment and experience-based feedback

## Limitations

- Single institution (unique population, structured lifestyle)
- Observational design (no causal inference)
- Imperfect proxy measures
- Unmeasured confounders (motivation, personality, prior experience)
- Cross-sectional analysis (Fall 2024 only)

## Citation

If you use this code or reference these findings, please cite:

```bibtex
@article{day2025divergent,
  title={Divergent Predictors of West Point Cadet Performance Across Academic, Physical, and Military Domains},
  author={Day, Jonathan and Pleuss, Jim and Shafer, Cooper},
  journal={[Preprint]},
  year={2025},
  institution={United States Military Academy}
}
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Data collection supported by USARIEM (U.S. Army Research Institute of Environmental Medicine)
- 238 West Point cadets who participated in Fall 2024 study
- R Core Team and package developers (glmnet, tidyverse, cowplot)

## Contact

**Jonathan Day**  
Instructor, Department of Mathematical Sciences  
United States Military Academy, West Point, NY  
Email: [your-email]@westpoint.edu  
GitHub: [@your-username](https://github.com/your-username)

---

**Disclaimer:** The views expressed in this repository are those of the authors and do not reflect the official policy or position of the United States Military Academy, the Department of the Army, or the U.S. Government.
