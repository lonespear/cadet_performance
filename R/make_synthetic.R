#!/usr/bin/env Rscript
# make_synthetic.R - Generate SYNTHETIC sleep.csv and demog.csv from data/schema.csv.
#
#   Rscript R/make_synthetic.R
#
# Every value is simulated. Predictors are drawn independently from each column's
# rounded mean/SD, clipped to its rounded 5th-95th percentile band, with the
# study's column-level missing rates. Missingness is nested by participant (a
# participant missing a rarely-absent column is also missing the commonly-absent
# ones), mirroring how whole instruments go unrecorded rather than random cells. IDs are fabricated and free-text columns
# get placeholder labels. No synthetic row corresponds to a real person.
#
# The three outcomes carry a PLANTED signal on predictors chosen arbitrarily
# (not the study's findings), so the pipeline has a known answer to recover:
#   term_academic_scr  <- night_sleep_efficiency_mean (+), total_day_activity_minutes_mean (-)
#   term_physical_scr  <- active_minutes_mean (+)
#   term_military_scr  <- pure noise (exercises the null-model branch)

suppressPackageStartupMessages(library(tidyverse))

set.seed(20260917)
schema <- read_csv("data/schema.csv", show_col_types = FALSE,
                   col_types = cols(levels = col_character(), .default = col_guess()))

n_rows <- function(f) as.integer(schema$levels[schema$file == f & schema$column == ".n_rows"])

simulate_col <- function(spec, n, u) {
  x <- switch(spec$kind,
    numeric = {
      v <- rnorm(n, spec$mean, if (is.na(spec$sd) || spec$sd == 0) abs(spec$mean) * 0.1 + 1e-6 else spec$sd)
      round(pmin(pmax(v, spec$lo), spec$hi), spec$decimals)
    },
    code  = as.numeric(sample(str_split_1(spec$levels, fixed("|")), n, replace = TRUE)),
    text  = sprintf("category_%02d", sample.int(as.integer(spec$levels), n, replace = TRUE)),
    empty = rep(NA, n)
  )
  x[u < spec$p_missing] <- NA
  x
}

simulate_file <- function(f, ids) {
  specs <- schema %>% filter(file == f, kind != "meta")
  n <- length(ids)
  u <- runif(n)  # one missingness propensity per participant
  cols <- map(seq_len(nrow(specs)), function(i) {
    s <- specs[i, ]
    if (s$kind == "id") ids else simulate_col(s, n, u)
  })
  out <- set_names(cols, specs$column) %>% as_tibble()
  attr(out, "u") <- u
  out
}

# Fabricated IDs: demog covers every synthetic volunteer, sleep a subset
demog_ids <- sample(5001:5999, n_rows("demog"))
sleep_ids <- sample(demog_ids, n_rows("sleep"))

sleep <- simulate_file("sleep", sleep_ids)
demog <- simulate_file("demog", demog_ids)
demog_u <- attr(demog, "u")

# ---- Planted outcome signal ------------------------------------------------
z <- function(v) { v <- (v - mean(v, na.rm = TRUE)) / sd(v, na.rm = TRUE); replace_na(v, 0) }
drivers <- sleep %>%
  transmute(volunteer_number = id,
            a1 = z(night_sleep_efficiency_mean),
            a2 = z(total_day_activity_minutes_mean),
            p1 = z(active_minutes_mean))
demog <- demog %>% left_join(drivers, by = "volunteer_number") %>%
  mutate(across(c(a1, a2, p1), ~replace_na(.x, 0)))

plant <- function(col, signal) {
  stopifnot(col %in% schema$column[schema$file == "demog"])
  s <- schema %>% filter(file == "demog", column == col)
  y <- s$mean + s$sd * (signal + rnorm(length(signal), 0, sqrt(max(0.2, 1 - var(signal)))))
  y <- round(y, s$decimals)
  y[demog_u < s$p_missing] <- NA
  y
}
demog <- demog %>%
  mutate(term_academic_scr = plant("term_academic_scr", 0.5 * a1 - 0.4 * a2),
         term_physical_scr = plant("term_physical_scr", 0.5 * p1),
         term_military_scr = plant("term_military_scr", 0 * a1)) %>%
  select(-a1, -a2, -p1)

dir.create("data/synthetic", recursive = TRUE, showWarnings = FALSE)
write_csv(sleep, "data/synthetic/sleep.csv", na = "")
write_csv(demog, "data/synthetic/demog.csv", na = "")
cat("Wrote SYNTHETIC data/synthetic/sleep.csv (", nrow(sleep), "rows ) and demog.csv (",
    nrow(demog), "rows )\n")
