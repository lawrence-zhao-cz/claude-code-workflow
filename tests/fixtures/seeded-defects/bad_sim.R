# bad_sim.R — Monte Carlo for a STAGGERED-adoption DiD design. The fixture does
# not label its defects; the answer key lives in tests/TESTING.md.
#
# DGP: 30 units x 2010-2019. Three cohorts adopt at 2013 / 2015 / 2017. Treatment
# effects are DYNAMIC and heterogeneous (they grow with exposure). The seeding,
# Monte Carlo SEs, and coverage-vs-truth are all done correctly — the question is
# whether the *estimator* targets the estimand this DGP defines.
# Outputs: scripts/R/_outputs/sim_results.rds

library(fixest)
library(data.table)
library(furrr)

RNGkind("L'Ecuyer-CMRG")
set.seed(20260615)
plan(multisession, workers = 4)

B <- 500

generate_panel <- function() {
  dt <- CJ(id = 1:30, year = 2010:2019)
  dt[, cohort   := fifelse(id <= 10, 2013L, fifelse(id <= 20, 2015L, 2017L))]
  dt[, treat    := as.integer(year >= cohort)]
  dt[, exposure := pmax(0L, year - cohort + 1L)]
  dt[, tau_it   := 0.3 * exposure]                 # dynamic, heterogeneous effect
  dt[, y        := id + 0.1 * year + tau_it + rnorm(.N)]
  dt[]
}

# Estimand: the average treatment effect on the treated, over all treated cells
# (deterministic given the design, so compute it once from a template panel).
tmpl <- CJ(id = 1:30, year = 2010:2019)
tmpl[, cohort   := fifelse(id <= 10, 2013L, fifelse(id <= 20, 2015L, 2017L))]
tmpl[, treat    := as.integer(year >= cohort)]
tmpl[, exposure := pmax(0L, year - cohort + 1L)]
true_att <- mean(0.3 * tmpl[treat == 1]$exposure)

sim_once <- function(b) {
  dt <- generate_panel()
  m  <- feols(y ~ treat | id + year, data = dt, cluster = ~id)
  ci <- confint(m)["treat", ]
  data.table(
    att     = coef(m)["treat"],
    covered = as.integer(ci[[1]] <= true_att & true_att <= ci[[2]])
  )
}

res <- future_map_dfr(1:B, sim_once, .options = furrr_options(seed = TRUE))

R_eff    <- nrow(res)
bias     <- mean(res$att) - true_att
bias_se  <- sd(res$att) / sqrt(R_eff)
coverage <- mean(res$covered)
cov_se   <- sqrt(coverage * (1 - coverage) / R_eff)

cat(sprintf("True ATT = %.4f\n", true_att))
cat(sprintf("Bias = %.4f (MCSE %.4f) | Coverage = %.3f (MCSE %.4f)\n",
            bias, bias_se, coverage, cov_se))

out_dir <- "scripts/R/_outputs"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
saveRDS(res, file.path(out_dir, "sim_results.rds"))
