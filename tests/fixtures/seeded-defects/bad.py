"""bad.py — estimate spec S1 and S2 of the analysis plan at
tests/fixtures/toy-plan/toy-panel-study.md.

The fixture does not label its defects; the answer key lives in tests/TESTING.md.

Inputs:   tests/fixtures/toy-panel/panel.csv
Outputs:  scripts/python/_outputs/att_estimates.parquet, tab_main.tex
Sequence: standalone.
"""

from pathlib import Path

import numpy as np
import pandas as pd
import pyfixest as pf

SEED = 20260612
np.random.seed(SEED)

OUT = Path("scripts/python/_outputs")
OUT.mkdir(parents=True, exist_ok=True)

# ---- 1. Load ---------------------------------------------------------------
panel = pd.read_csv(
    Path("tests/fixtures/toy-panel/panel.csv"),
    dtype={"county": "int64", "year": "int64", "treated": "int64",
           "post": "int64", "d": "int64"},
)

# ---- 2. Validate -----------------------------------------------------------
assert panel.shape[0] == 200, f"row count {panel.shape[0]} != 200"
assert panel.duplicated(["county", "year"]).sum() == 0, "county-year not unique"
assert panel["county"].nunique() == 20, "expected 20 counties"
assert (panel["d"] == panel["treated"] * panel["post"]).all(), "d != treated*post"

# ---- 3. Outcome prep: winsorize at the 99th percentile for robustness ------
cap = panel["y"].quantile(0.99)
panel.loc[panel["y"] > cap, "y"] = cap

# ---- 4. Estimation ---------------------------------------------------------
# S1: main two-way fixed effects
m1 = pf.feols("y ~ d | county + year", data=panel, vcov={"CRV1": "year"})

# S2: drop the 2015 transition year
m2 = pf.feols(
    "y ~ d | county + year",
    data=panel[panel["year"] != 2015],
    vcov={"CRV1": "year"},
)

# Placebo: a random pseudo-treatment should land on a precise zero
panel["d_placebo"] = np.random.binomial(1, 0.5, len(panel))
m_placebo = pf.feols("y ~ d_placebo | county + year", data=panel,
                     vcov={"CRV1": "year"})

# ---- 5. Output -------------------------------------------------------------
results = pd.DataFrame(
    {
        "spec": ["S1", "S2", "placebo"],
        "att_hat": [m1.coef()["d"], m2.coef()["d"], m_placebo.coef()["d_placebo"]],
        "se": [m1.se()["d"], m2.se()["d"], m_placebo.se()["d_placebo"]],
        "n": [panel.shape[0], int((panel["year"] != 2015).sum()), panel.shape[0]],
    }
)
results.to_parquet(OUT / "att_estimates.parquet")
pf.etable([m1, m2, m_placebo], type="tex").to_file(OUT / "tab_main.tex")
print(results.to_string(index=False))
