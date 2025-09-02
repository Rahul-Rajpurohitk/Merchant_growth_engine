"""
T-learner uplift with scikit-learn models (Classifier for binary outcomes, Regressor for continuous).
Includes Qini & AUUC metrics and a helper to produce ranked targeting lists.
"""

from __future__ import annotations
from typing import List, Tuple, Optional
import numpy as np
import pandas as pd
from sklearn.ensemble import GradientBoostingClassifier, GradientBoostingRegressor
from sklearn.model_selection import train_test_split
from sklearn.metrics import roc_auc_score


class UpliftTLearner:
    """Wrapper class for T-learner uplift modeling"""
    
    def __init__(self, outcome_type='binary', **kwargs):
        self.outcome_type = outcome_type
        self.kwargs = kwargs
        self.fitted = False
        
    def fit(self, X, w, y):
        """Fit the uplift model"""
        if isinstance(X, pd.DataFrame):
            X = X.values
        if isinstance(w, pd.Series):
            w = w.values
        if isinstance(y, pd.Series):
            y = y.values
            
        if self.outcome_type == 'binary':
            self.uplift_scores = t_learner_binary(X, y, w, **self.kwargs)
        else:
            self.uplift_scores = t_learner_continuous(X, y, w, **self.kwargs)
            
        self.fitted = True
        return self
        
    def predict_uplift(self, X):
        """Predict uplift scores"""
        if not self.fitted:
            raise ValueError("Model must be fitted first")
        return self.uplift_scores


def t_learner_binary(X: np.ndarray, y: np.ndarray, w: np.ndarray,
                     n_estimators: int = 300, max_depth: int = 3, subsample: float = 0.8,
                     random_state: int = 42) -> np.ndarray:
    """Binary outcome uplift (probability of success). Returns tau_hat = p1(x) - p0(x)."""
    clf_t = GradientBoostingClassifier(n_estimators=n_estimators, max_depth=max_depth,
                                       subsample=subsample, random_state=random_state)
    clf_c = GradientBoostingClassifier(n_estimators=n_estimators, max_depth=max_depth,
                                       subsample=subsample, random_state=random_state)
    clf_t.fit(X[w == 1], y[w == 1])
    clf_c.fit(X[w == 0], y[w == 0])
    p1 = clf_t.predict_proba(X)[:, 1]
    p0 = clf_c.predict_proba(X)[:, 1]
    return p1 - p0


def t_learner_continuous(X: np.ndarray, y: np.ndarray, w: np.ndarray,
                         n_estimators: int = 300, max_depth: int = 3, subsample: float = 0.8,
                         random_state: int = 42) -> np.ndarray:
    """Continuous outcome uplift (e.g., CM). Returns tau_hat = y1_hat - y0_hat."""
    reg_t = GradientBoostingRegressor(n_estimators=n_estimators, max_depth=max_depth,
                                      subsample=subsample, random_state=random_state)
    reg_c = GradientBoostingRegressor(n_estimators=n_estimators, max_depth=max_depth,
                                      subsample=subsample, random_state=random_state)
    reg_t.fit(X[w == 1], y[w == 1])
    reg_c.fit(X[w == 0], y[w == 0])
    y1 = reg_t.predict(X)
    y0 = reg_c.predict(X)
    return y1 - y0


def qini_auc(y: np.ndarray, w: np.ndarray, uplift: np.ndarray) -> float:
    """
    Approximate Qini AUC. Larger is better.
    """
    order = np.argsort(-uplift)
    y_ord, w_ord = y[order], w[order]
    p_t = w.mean()
    # incremental gain curve
    gains = np.cumsum((y_ord * w_ord) - (y_ord * (1 - w_ord) * (p_t / max(1 - p_t, 1e-9))))
    xs = np.arange(1, len(gains) + 1) / len(gains)
    return np.trapz(gains, xs)


def uplift_at_k(uplift: np.ndarray, y: np.ndarray, w: np.ndarray, k: float = 0.2) -> float:
    """Mean uplift for top-k fraction."""
    n = len(uplift)
    top = int(np.ceil(n * k))
    idx = np.argsort(-uplift)[:top]
    p_t = w.mean()
    gain = ((y[idx] * w[idx]) - (y[idx] * (1 - w[idx]) * (p_t / max(1 - p_t, 1e-9)))).mean()
    return float(gain)
