"""
DiD and event-study helpers using statsmodels with cluster-robust SEs.
"""

from __future__ import annotations
from typing import Optional, List, Dict
import numpy as np
import pandas as pd
import statsmodels.formula.api as smf


def did_simple(df: pd.DataFrame,
               y: str,
               treat_col: str,
               post_col: str,
               entity_col: str,
               time_col: str,
               cluster_col: Optional[str] = None):
    """
    Classic two-way FE DiD:
      y_it = beta * (treated_i * post_t) + FE_i + FE_t + e_it
    """
    f = f"{y} ~ {treat_col}:{post_col} + C({entity_col}) + C({time_col})"
    model = smf.ols(formula=f, data=df)
    if cluster_col is None:
        return model.fit()
    return model.fit(cov_type='cluster', cov_kwds={'groups': df[cluster_col]})


def build_event_study_design(df: pd.DataFrame,
                             event_time_col: str,
                             treat_col: str,
                             window: int = 8,
                             ref: int = -1) -> pd.DataFrame:
    """
    Adds tau_k dummies interacted with treatment for k in [-window, window], excluding ref period (default -1).
    """
    out = df.copy()
    taus = list(range(-window, window + 1))
    if ref in taus:
        taus.remove(ref)
    for k in taus:
        out[f"tau_{k}"] = ((out[event_time_col] == k) & (out[treat_col] == 1)).astype(int)
    return out


def event_study(df: pd.DataFrame,
                y: str,
                entity_col: str,
                time_col: str,
                window: int = 8,
                ref: int = -1,
                cluster_col: Optional[str] = None):
    """
    Event-study with tau_k coefficients:
      y_it = sum_{k != ref} beta_k * 1[treated_i * event_time=k] + FE_i + FE_t + e_it
    """
    taus = [k for k in range(-window, window + 1) if k != ref]
    rhs = " + ".join([f"tau_{k}" for k in taus])
    f = f"{y} ~ {rhs} + C({entity_col}) + C({time_col})"
    model = smf.ols(formula=f, data=df)
    if cluster_col is None:
        fit = model.fit()
    else:
        fit = model.fit(cov_type='cluster', cov_kwds={'groups': df[cluster_col]})

    # Extract coefficients & CIs in tau order
    coefs = []
    for k in taus:
        name = f"tau_{k}"
        beta = fit.params.get(name, np.nan)
        ci = fit.conf_int().loc[name].tolist() if name in fit.params.index else [np.nan, np.nan]
        coefs.append({"tau": k, "beta": float(beta), "ci_low": float(ci[0]), "ci_high": float(ci[1])})
    return fit, pd.DataFrame(coefs).sort_values("tau")
