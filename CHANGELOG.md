# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-12-11

### Added
- Initial release of LASSO regression analysis for West Point cadet performance
- Complete analysis pipeline with 369 predictors across 3 performance domains
- 18 high-resolution publication-quality figures (300 DPI)
- Full LaTeX manuscript with APA-style citations
- Comprehensive diagnostic plots for model validation
- README with detailed usage instructions
- MIT License
- Data documentation and structure requirements

### Analysis Features
- 10-fold cross-validation for LASSO parameter selection
- One-standard-error rule (λ₁ₛₑ) for model parsimony
- Post-selection OLS inference with confidence intervals
- VIF calculations for multicollinearity assessment
- Shapiro-Wilk normality tests
- Residual diagnostics (4-panel plots)
- Q-Q plots and residual histograms

### Visualizations
- Cross-validation curves with λₘᵢₙ and λ₁ₛₑ indicators
- LASSO coefficient solution paths
- Feature selection vs. regularization parameter
- OLS coefficient plots with 95% CI
- Comprehensive diagnostic suites (LASSO and OLS)
- Normal Q-Q plots (comparison plots)
- Residual distribution histograms

### Documentation
- Complete README with usage examples
- Data structure documentation
- Contributing guidelines
- Citation information
- Repository structure diagram

### Manuscript
- Introduction with compelling research question
- Comprehensive methodology section
- Results with domain-specific interpretation
- Full discussion with practical implications
- Limitations and future directions
- 4 appendices with supplementary figures and tables

## [Unreleased]

### Planned
- Bootstrap confidence intervals for LASSO coefficients
- Cross-validation stability analysis
- Comparison with elastic net regression
- Interactive visualizations (Shiny dashboard)
- R Markdown automated report generation

### Under Consideration
- Non-linear modeling approaches (GAMs, random forests)
- Longitudinal analysis (if multi-semester data becomes available)
- Subgroup analyses (by sport type, prior service, etc.)
- Mediation analysis for cognitive pathway
- Python implementation

---

## Version History

### How to Read This Changelog
- **Added**: New features
- **Changed**: Changes in existing functionality
- **Deprecated**: Soon-to-be removed features
- **Removed**: Removed features
- **Fixed**: Bug fixes
- **Security**: Vulnerability patches

### Contributing
See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on proposing changes.
