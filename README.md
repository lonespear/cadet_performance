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

## Repository Structure

```
.
├── README.md                          # This file
├── manuscript.tex                     # LaTeX manuscript source
├── references.bib                     # Bibliography file
├── lasso_analysis.R                   # Main analysis script
├── figures/                           # Generated plots (300 DPI PNG)
│   ├── cv_lasso_term_*.png           # Cross-validation curves
│   ├── lasso_path_term_*.png         # Coefficient solution paths
│   ├── feature_count_term_*.png      # Feature selection vs lambda
│   ├── ols_coefficients_term_*.png   # OLS coefficient plots
│   ├── ols_diagnostics_term_*.png    # Model diagnostics (4-panel)
│   ├── qq_plots_term_*.png           # Normal Q-Q plots
│   └── residual_hist_term_*.png      # Residual distributions
├── data/                              # Raw data files (not included)
│   ├── sleep.csv
│   └── demog.csv
└── LICENSE                            # MIT License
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

1. **Prepare your data:**
   - Place `sleep.csv` and `demog.csv` in the `data/` directory
   - Data should include 369 continuous predictors and three outcome variables:
     - `term_academic_scr`
     - `term_physical_scr`
     - `term_military_scr`

2. **Run the analysis:**
   ```r
   source("lasso_analysis.R")
   ```

3. **Outputs:**
   - All figures saved to `figures/` directory as 300 DPI PNG files
   - Console output includes:
     - Feature counts for each outcome
     - OLS model summaries
     - VIF statistics
     - Shapiro-Wilk normality tests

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
