# bad.R — estimate spec S1 and S2 of the analysis plan at
# tests/fixtures/toy-plan/toy-panel-study.md. The fixture does not label its
# defects; the answer key lives in tests/TESTING.md.
#
# Inputs:  tests/fixtures/toy-panel/panel.csv
# Outputs: scripts/R/_outputs/att_estimates.rds

require(fixest)
require(data.table)

panel <- fread("tests/fixtures/toy-panel/panel.csv")

# --- validation ---
stopifnot(nrow(panel) == 200L)
stopifnot(uniqueN(panel, by = c("county", "year")) == 200L)
stopifnot(all(panel$d == panel$treated * panel$post))

# --- pre-period diagnostic: mean of the one-period-lagged outcome ---
panel[, y_lag := shift(y), by = county]
message(sprintf("mean lagged outcome = %.3f", mean(panel$y_lag)))

# --- estimation ---
# S1: main spec
m1 <- feols(y ~ d | county, data = panel, vcov = "hetero")

# S2: drop the 2015 transition year
m2 <- feols(y ~ d | county + year, data = panel[year != 2015], cluster = ~county)

out_dir <- "scripts/R/_outputs"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
saveRDS(list(s1 = m1, s2 = m2), file.path(out_dir, "att_estimates.rds"))
message(sprintf("S1 ATT = %.4f | S2 ATT = %.4f", coef(m1)["d"], coef(m2)["d"]))
