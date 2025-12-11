# Contributing to Cadet Performance Analysis

Thank you for your interest in contributing to this project! This document provides guidelines for contributions.

## How to Contribute

### Reporting Issues

If you find a bug, have a question, or want to suggest an improvement:

1. Check existing [Issues](https://github.com/[your-username]/[repo-name]/issues) to avoid duplicates
2. Open a new issue with:
   - Clear, descriptive title
   - Detailed description of the problem/suggestion
   - Steps to reproduce (if applicable)
   - Expected vs. actual behavior
   - R version and package versions (`sessionInfo()`)

### Suggesting Enhancements

We welcome suggestions for:
- Additional analyses or visualizations
- Code optimizations
- Documentation improvements
- Alternative modeling approaches
- Extensions to other performance domains

Please open an issue with the `enhancement` label.

### Pull Requests

1. **Fork** the repository
2. **Create a branch** for your feature: `git checkout -b feature/your-feature-name`
3. **Make your changes**:
   - Follow existing code style
   - Add comments for complex logic
   - Update documentation if needed
4. **Test** your changes:
   - Ensure code runs without errors
   - Check that figures are generated correctly
   - Verify LaTeX compiles if you modified the manuscript
5. **Commit** with clear messages: `git commit -m "Add: brief description"`
6. **Push** to your fork: `git push origin feature/your-feature-name`
7. **Open a Pull Request** with:
   - Description of changes
   - Rationale for the change
   - Any testing performed

## Code Style

### R Code
- Use `tidyverse` style guide
- Use `<-` for assignment (not `=`)
- Meaningful variable names (no single letters except in math formulas)
- Comment complex operations
- Keep functions under 50 lines when possible

### LaTeX
- One sentence per line (makes diffs cleaner)
- Use `\label{}` for all figures/tables
- Reference citations with `\parencite{}` or `\textcite{}`
- Follow APA style for the manuscript

## Project Structure

```
.
├── lasso_analysis.R       # Main analysis script (DO NOT MODIFY without discussion)
├── manuscript.tex         # LaTeX source (coordinate changes with authors)
├── references.bib         # Add new references here
└── figures/               # Auto-generated (do not commit manually edited figures)
```

## Areas Open for Contribution

**High Priority:**
- [ ] Additional diagnostic plots (leverage plots, influence measures)
- [ ] Bootstrap confidence intervals for LASSO coefficients
- [ ] Cross-validation stability analysis
- [ ] Comparison with elastic net or ridge regression

**Medium Priority:**
- [ ] Interactive visualizations (plotly, shiny)
- [ ] Automated report generation (R Markdown)
- [ ] Unit tests for data preprocessing
- [ ] Performance benchmarking

**Low Priority (but welcome):**
- [ ] Python implementation
- [ ] Julia implementation
- [ ] Docker containerization

## Questions?

Contact **Jonathan Day** at [email]@westpoint.edu or open a discussion in the Issues tab.

## Code of Conduct

This project adheres to professional standards of conduct:
- Be respectful and constructive
- Focus on ideas, not individuals
- Accept feedback gracefully
- Recognize that this is military-sponsored research with IRB oversight

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
