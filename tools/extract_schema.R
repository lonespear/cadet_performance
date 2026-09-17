#!/usr/bin/env Rscript
# extract_schema.R - Summarise the REAL study data into an aggregate-only schema.
#
# Run by an authorized study team member, on an authorized machine:
#   CADET_DATA_DIR=/path/to/restricted Rscript tools/extract_schema.R
#
# Output (data/schema.csv) holds per-column summaries only: type, missing rate,
# rounded mean/SD, rounded 5th/95th percentiles, and the set of numeric codes for
# low-cardinality columns. No row-level values, IDs, or free-text categories are
# written; free-text columns are reduced to a level count. Review the file before
# committing it.

suppressPackageStartupMessages(library(tidyverse))

data_dir <- Sys.getenv("CADET_DATA_DIR")
if (data_dir == "") stop("Set CADET_DATA_DIR to the directory holding the restricted CSVs.")

id_cols <- c(sleep = "id", demog = "volunteer_number")

summarise_col <- function(x, name, file) {
  base <- tibble(file = file, column = name, kind = NA_character_,
                 p_missing = round(mean(is.na(x)), 2),
                 mean = NA_real_, sd = NA_real_, lo = NA_real_, hi = NA_real_,
                 decimals = NA_integer_, levels = NA_character_)
  obs <- x[!is.na(x)]

  if (name == id_cols[[file]]) return(mutate(base, kind = "id"))
  if (length(obs) == 0) return(mutate(base, kind = "empty"))

  if (!is.numeric(obs)) {
    k <- length(unique(obs))
    return(mutate(base, kind = if (k <= 1) "empty" else "text", levels = as.character(k)))
  }

  distinct <- sort(unique(obs))
  if (all(obs == round(obs)) && length(distinct) <= 10) {
    return(mutate(base, kind = "code", levels = paste(distinct, collapse = "|")))
  }

  decimals <- obs %>% format(scientific = FALSE, trim = TRUE, drop0trailing = TRUE) %>%
    str_extract("(?<=\\.)\\d+$") %>% nchar() %>% replace_na(0L) %>% max() %>% min(3L)
  q <- quantile(obs, c(0.05, 0.95), names = FALSE)
  mutate(base, kind = "numeric",
         mean = signif(mean(obs), 3), sd = signif(sd(obs), 3),
         lo = signif(q[1], 3), hi = signif(q[2], 3),
         decimals = as.integer(decimals))
}

schema <- map_dfr(names(id_cols), function(file) {
  d <- read_csv(file.path(data_dir, paste0(file, ".csv")), show_col_types = FALSE)
  n_rows <- tibble(file = file, column = ".n_rows", kind = "meta", levels = as.character(nrow(d)))
  bind_rows(n_rows, imap_dfr(d, ~summarise_col(.x, .y, file)))
})

dir.create("data", showWarnings = FALSE)
write_csv(schema, "data/schema.csv", na = "")
cat("Wrote data/schema.csv:", nrow(schema), "rows\n")
print(count(schema, file, kind))
