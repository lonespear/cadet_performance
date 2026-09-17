#!/usr/bin/env Rscript
# check_no_leak.R - Confirm the synthetic files share nothing row-level with the real data.
#
# Run by an authorized study team member before every commit that touches data/:
#   CADET_DATA_DIR=/path/to/restricted Rscript tools/check_no_leak.R
#
# Fails (non-zero exit) if any synthetic ID matches a real ID, any synthetic row
# reproduces a real row on its numeric columns, or any real free-text value
# appears in the synthetic files.

suppressPackageStartupMessages(library(tidyverse))

data_dir <- Sys.getenv("CADET_DATA_DIR")
if (data_dir == "") stop("Set CADET_DATA_DIR to the directory holding the restricted CSVs.")

id_cols <- c(sleep = "id", demog = "volunteer_number")
problems <- character()

for (f in names(id_cols)) {
  real <- read_csv(file.path(data_dir, paste0(f, ".csv")), show_col_types = FALSE)
  syn  <- read_csv(file.path("data/synthetic", paste0(f, ".csv")), show_col_types = FALSE)
  id <- id_cols[[f]]

  shared_ids <- intersect(real[[id]], syn[[id]])
  if (length(shared_ids) > 0) problems <- c(problems, sprintf("%s: %d synthetic IDs match real IDs", f, length(shared_ids)))

  num <- intersect(names(real)[sapply(real, is.numeric)], names(syn)[sapply(syn, is.numeric)]) %>% setdiff(id)
  key <- function(d) do.call(paste, c(d[num], sep = "\r"))
  dup_rows <- sum(key(syn) %in% key(real))
  if (dup_rows > 0) problems <- c(problems, sprintf("%s: %d synthetic rows reproduce a real row", f, dup_rows))

  txt <- names(real)[!sapply(real, is.numeric)]
  real_text <- unique(na.omit(unlist(real[txt])))
  syn_text  <- unique(na.omit(unlist(syn[intersect(txt, names(syn))])))
  leaked <- intersect(as.character(real_text), as.character(syn_text))
  if (length(leaked) > 0) problems <- c(problems, sprintf("%s: %d real text values appear in synthetic data", f, length(leaked)))

  cat(sprintf("%-6s ids shared: %d | rows reproduced: %d | text values leaked: %d\n",
              f, length(shared_ids), dup_rows, length(leaked)))
}

if (length(problems) > 0) {
  cat("\nLEAK CHECK FAILED:\n", paste("-", problems, collapse = "\n"), "\n")
  quit(status = 1)
}
cat("\nLeak check passed.\n")
