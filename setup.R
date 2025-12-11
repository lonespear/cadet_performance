#!/usr/bin/env Rscript
# setup.R - Install required R packages for cadet performance analysis

cat("=====================================\n")
cat("Cadet Performance Analysis Setup\n")
cat("=====================================\n\n")

# Check R version
r_version <- as.numeric(paste0(R.version$major, ".", R.version$minor))
if (r_version < 4.3) {
  warning("R version 4.3.0 or higher recommended. You have ", 
          R.version.string, "\n")
  readline(prompt = "Press [enter] to continue anyway, or Ctrl+C to exit: ")
}

# List of required packages
packages <- c(
  "tidyverse",   # Data manipulation and visualization
  "glmnet",      # LASSO and elastic net regression
  "car",         # VIF calculations
  "cowplot",     # Publication-quality plot themes
  "gridExtra",   # Multi-panel figure layouts
  "scales",      # Plot axis scaling
  "broom"        # Model tidying and summary
)

cat("Checking for required packages...\n\n")

# Check which packages are already installed
installed <- packages %in% rownames(installed.packages())
missing <- packages[!installed]

if (length(missing) == 0) {
  cat("✓ All required packages are already installed!\n\n")
} else {
  cat("Installing missing packages:\n")
  for (pkg in missing) {
    cat("  -", pkg, "\n")
  }
  cat("\n")
  
  # Install missing packages
  install.packages(missing, 
                   dependencies = TRUE, 
                   repos = "https://cloud.r-project.org/")
  
  cat("\n✓ Installation complete!\n\n")
}

# Load packages to verify installation
cat("Verifying package installation...\n")
success <- TRUE

for (pkg in packages) {
  result <- tryCatch({
    suppressPackageStartupMessages(library(pkg, character.only = TRUE))
    cat("  ✓", pkg, "\n")
    TRUE
  }, error = function(e) {
    cat("  ✗", pkg, "- FAILED\n")
    cat("    Error:", conditionMessage(e), "\n")
    FALSE
  })
  
  if (!result) success <- FALSE
}

cat("\n")

if (success) {
  cat("=====================================\n")
  cat("✓ Setup complete!\n")
  cat("=====================================\n\n")
  cat("All packages installed and loaded successfully.\n")
  cat("You can now run: source('lasso_analysis.R')\n\n")
  
  # Print session info for troubleshooting
  cat("Session information:\n")
  print(sessionInfo())
  
} else {
  cat("=====================================\n")
  cat("✗ Setup incomplete\n")
  cat("=====================================\n\n")
  cat("Some packages failed to install or load.\n")
  cat("Please check the error messages above and try:\n")
  cat("  1. Updating R to version 4.3.0 or higher\n")
  cat("  2. Installing packages manually: install.packages('package_name')\n")
  cat("  3. Checking for system dependencies (especially for tidyverse)\n\n")
}

# Create directories if they don't exist
if (!dir.exists("figures")) {
  dir.create("figures")
  cat("Created 'figures/' directory\n")
}

if (!dir.exists("data")) {
  dir.create("data")
  cat("Created 'data/' directory\n")
  cat("  → See data/README.md for data requirements\n")
}

cat("\n")
