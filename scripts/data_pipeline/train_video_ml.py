"""Train and evaluate the exercise-category classifier from pose/motion features.

Uses the group-aware splits produced by prepare_video_dataset.py (all clips of
an exercise stay in one split) and reports clip-level and exercise-level
metrics, a motion-only baseline, and squat/curl repetition-cycle POC results.
"""

from __future__ import annotations

import json
import sys
from collections import Counter, defaultdict
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

import joblib
import numpy as np
from sklearn.ensemble import ExtraTreesClassifier, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, classification_report, confusion_matrix, f1_score
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.svm import SVC

ROOT_DIR = Path(__file__).resolve().parents[2]
FEATURES_PATH = ROOT_DIR / "data" / "processed" / "cv_pose_features.json"
CATALOG_PATH = ROOT_DIR / "data" / "processed" / "video_catalog.json"
MODEL_DIR = ROOT_DIR / "data" / "processed" / "models"
MODEL_PATH = MODEL_DIR / "exercise_classifier.joblib"
REPORT_PATH = ROOT_DIR / "data" / "processed" / "ml_report.json"
RANDOM_STATE = 42


def load_dataset() -> tuple[list[dict[str, Any]], list[str]]:
    payload = json.loads(FEATURES_PATH.read_text(encoding="utf-8"))
    items = [item for item in payload["items"] if item.get("pose_ok") and item.get("category")]
    feature_names = sorted(
        {key for item in items for key, value in item["features"].items() if isinstance(value, (int, float))}
    )
    return items, feature_names


def build_matrix(items: list[dict[str, Any]], feature_names: list[str]) -> np.ndarray:
    rows = []
    for item in items:
        features = item["features"]
        row = [float(features.get(name, 0.0) or 0.0) for name in feature_names]
        # Derived kinematic ratios that are scale invariant.
        torso = max(float(features.get("torso_length_mean", 0.0) or 0.0), 1e-3)
        row.append(float(features.get("wrist_y_range", 0.0) or 0.0) / torso)
        row.append(float(features.get("ankle_y_range", 0.0) or 0.0) / torso)
        row.append(float(features.get("hip_y_range", 0.0) or 0.0) / torso)
        row.append(float(features.get("shoulder_y_range", 0.0) or 0.0) / torso)
        row.append(float(features.get("pixel_motion_mean", 0.0) or 0.0) * float(features.get("detection_rate", 0.0) or 0.0))
        rows.append(row)
    return np.array(rows, dtype=float)


def evaluate(y_true: list[str], y_pred: list[str], labels: list[str]) -> dict[str, Any]:
    return {
        "accuracy": round(float(accuracy_score(y_true, y_pred)), 4),
        "macro_f1": round(float(f1_score(y_true, y_pred, average="macro", zero_division=0)), 4),
        "weighted_f1": round(float(f1_score(y_true, y_pred, average="weighted", zero_division=0)), 4),
        "support": len(y_true),
        "confusion_matrix": confusion_matrix(y_true, y_pred, labels=labels).tolist(),
        "per_class": {
            label: {
                key: round(float(value), 4) if isinstance(value, float) else value
                for key, value in report.items()
                if key in ("precision", "recall", "f1-score", "support")
            }
            for label, report in classification_report(
                y_true, y_pred, labels=labels, output_dict=True, zero_division=0
            ).items()
            if label in labels
        },
    }


def exercise_level_predictions(
    items: list[dict[str, Any]], probabilities: np.ndarray, classes: list[str]
) -> tuple[list[str], list[str], list[dict[str, Any]]]:
    grouped: dict[str, list[int]] = defaultdict(list)
    for idx, item in enumerate(items):
        grouped[item["exercise_id"]].append(idx)
    y_true: list[str] = []
    y_pred: list[str] = []
    details: list[dict[str, Any]] = []
    for exercise_id, indices in sorted(grouped.items()):
        mean_probs = probabilities[indices].mean(axis=0)
        predicted = classes[int(np.argmax(mean_probs))]
        truth = items[indices[0]]["category"]
        y_true.append(truth)
        y_pred.append(predicted)
        details.append(
            {
                "exercise_id": exercise_id,
                "exercise_name": items[indices[0]].get("exercise_name", ""),
                "clips": len(indices),
                "true_category": truth,
                "predicted_category": predicted,
                "confidence": round(float(mean_probs.max()), 4),
            }
        )
    return y_true, y_pred, details


def main() -> int:
    if not FEATURES_PATH.exists():
        print("Pose features missing; run extract_pose_dataset.py first.", file=sys.stderr)
        return 1
    items, base_features = load_dataset()
    if not items:
        print("No pose-extracted clips available.", file=sys.stderr)
        return 1

    X = build_matrix(items, base_features)
    feature_names = base_features + [
        "ratio_wrist_y_range_torso",
        "ratio_ankle_y_range_torso",
        "ratio_hip_y_range_torso",
        "ratio_shoulder_y_range_torso",
        "weighted_pixel_motion",
    ]
    y = np.array([item["category"] for item in items])
    splits = np.array([item["split"] for item in items])
    labels = sorted(set(y.tolist()))

    train_idx = np.where(splits == "train")[0]
    val_idx = np.where(splits == "val")[0]
    test_idx = np.where(splits == "test")[0]
    if len(train_idx) == 0 or len(val_idx) == 0 or len(test_idx) == 0:
        print("Splits are empty.", file=sys.stderr)
        return 1

    X_train, y_train = X[train_idx], y[train_idx]
    X_val, y_val = X[val_idx], y[val_idx]
    X_test, y_test = X[test_idx], y[test_idx]

    candidates: dict[str, Any] = {
        "logistic_regression": Pipeline(
            [
                ("scaler", StandardScaler()),
                (
                    "clf",
                    LogisticRegression(
                        max_iter=3000, C=1.0, class_weight="balanced", random_state=RANDOM_STATE
                    ),
                ),
            ]
        ),
        "random_forest": RandomForestClassifier(
            n_estimators=500,
            max_depth=None,
            min_samples_leaf=1,
            class_weight="balanced_subsample",
            random_state=RANDOM_STATE,
            n_jobs=-1,
        ),
        "extra_trees": ExtraTreesClassifier(
            n_estimators=500,
            class_weight="balanced",
            random_state=RANDOM_STATE,
            n_jobs=-1,
        ),
        "svc_rbf": Pipeline(
            [
                ("scaler", StandardScaler()),
                ("clf", SVC(C=3.0, gamma="scale", probability=True, class_weight="balanced", random_state=RANDOM_STATE)),
            ]
        ),
    }

    val_results: dict[str, Any] = {}
    best_name = ""
    best_score = -1.0
    best_model: Any = None
    classes = labels
    for name, model in candidates.items():
        model.fit(X_train, y_train)
        val_pred = model.predict(X_val)
        clip_metrics = {
            "accuracy": round(float(accuracy_score(y_val, val_pred)), 4),
            "macro_f1": round(float(f1_score(y_val, val_pred, average="macro", zero_division=0)), 4),
        }
        probs = model.predict_proba(X_val)
        model_classes = [str(c) for c in model.classes_]
        ex_true, ex_pred, _ = exercise_level_predictions(
            [items[i] for i in val_idx], probs, model_classes
        )
        ex_metrics = {
            "accuracy": round(float(accuracy_score(ex_true, ex_pred)), 4),
            "macro_f1": round(float(f1_score(ex_true, ex_pred, average="macro", zero_division=0)), 4),
        }
        val_results[name] = {"clip": clip_metrics, "exercise": ex_metrics}
        ranking = ex_metrics["macro_f1"] * 0.6 + clip_metrics["macro_f1"] * 0.4
        if ranking > best_score:
            best_score = ranking
            best_name = name
            best_model = model
        print(f"[val] {name}: clips={clip_metrics}, exercises={ex_metrics}", flush=True)

    best_model.fit(X[train_idx], y[train_idx])
    classes = [str(c) for c in best_model.classes_]
    test_pred = best_model.predict(X_test)
    test_probs = best_model.predict_proba(X_test)
    test_clip_metrics = evaluate(y_test.tolist(), test_pred.tolist(), classes)
    ex_true, ex_pred, ex_details = exercise_level_predictions(
        [items[i] for i in test_idx], test_probs, classes
    )
    test_exercise_metrics = evaluate(ex_true, ex_pred, classes)

    # Motion-only baseline (no pose features) for comparison.
    motion_features = ["pixel_motion_mean", "pixel_motion_std", "pixel_motion_max", "bbox_width_std", "bbox_height_std"]
    motion_idx = [feature_names.index(name) for name in motion_features]
    baseline = Pipeline(
        [("scaler", StandardScaler()), ("clf", LogisticRegression(max_iter=2000, class_weight="balanced"))]
    )
    baseline.fit(X_train[:, motion_idx], y_train)
    baseline_pred = baseline.predict(X_test[:, motion_idx])
    baseline_probs = baseline.predict_proba(X_test[:, motion_idx])
    baseline_clip = {
        "accuracy": round(float(accuracy_score(y_test, baseline_pred)), 4),
        "macro_f1": round(float(f1_score(y_test, baseline_pred, average="macro", zero_division=0)), 4),
    }
    base_ex_true, base_ex_pred, _ = exercise_level_predictions(
        [items[i] for i in test_idx], baseline_probs, [str(c) for c in baseline.classes_]
    )
    baseline_exercise = {
        "accuracy": round(float(accuracy_score(base_ex_true, base_ex_pred)), 4),
        "macro_f1": round(float(f1_score(base_ex_true, base_ex_pred, average="macro", zero_division=0)), 4),
    }

    # Repetition-cycle POC from angle series.
    poc_items = []
    for item in items:
        name = (item.get("exercise_name") or "").lower()
        if any(keyword in name for keyword in ("squat", "curl")):
            joint = "knee" if "squat" in name else "elbow"
            estimate = (item.get("reps") or {}).get(joint, {})
            poc_items.append(
                {
                    "filename": item["filename"],
                    "exercise_name": item["exercise_name"],
                    "category": item["category"],
                    "joint": joint,
                    "estimated_reps": estimate.get("reps", 0),
                    "amplitude_deg": estimate.get("amplitude_deg", 0.0),
                    "confidence": estimate.get("confidence", 0.0),
                }
            )

    MODEL_DIR.mkdir(parents=True, exist_ok=True)
    joblib.dump(
        {"model": best_model, "feature_names": feature_names, "labels": classes, "trained_at": datetime.now(timezone.utc).isoformat()},
        MODEL_PATH,
    )

    report = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "task": "exercise category classification from pose landmarks and pixel motion",
        "labels": labels,
        "model_selected": best_name,
        "feature_count": len(feature_names),
        "feature_names": feature_names,
        "dataset": {
            "clips_total": int(len(items)),
            "clips_train": int(len(train_idx)),
            "clips_val": int(len(val_idx)),
            "clips_test": int(len(test_idx)),
            "exercises_total": len({item["exercise_id"] for item in items}),
            "exercises_train": len({items[i]["exercise_id"] for i in train_idx}),
            "exercises_val": len({items[i]["exercise_id"] for i in val_idx}),
            "exercises_test": len({items[i]["exercise_id"] for i in test_idx}),
            "class_distribution_train": dict(Counter(y_train.tolist())),
            "class_distribution_val": dict(Counter(y_val.tolist())),
            "class_distribution_test": dict(Counter(y_test.tolist())),
            "split_policy": "group split by exercise_id (no clip of an exercise in two splits)",
        },
        "validation": val_results,
        "test_clip_level": test_clip_metrics,
        "test_exercise_level": test_exercise_metrics,
        "test_exercise_predictions": ex_details,
        "baseline_motion_only": {"clip": baseline_clip, "exercise": baseline_exercise},
        "rep_count_poc": {
            "method": "baseline-crossing cycle detector on fused left/right joint angles (sampled at 24 frames/clip)",
            "items": poc_items,
        },
        "artifacts": {"model": str(MODEL_PATH.relative_to(ROOT_DIR))},
        "limitations": [
            "Small dataset (120 clips, 92 exercises) from a single video contributor style; metrics are indicative, not benchmark-grade.",
            "Category labels come from wger exercise metadata, not from manual video annotation; noisy labels cap achievable accuracy.",
            "Repetition-cycle estimates are heuristic angle oscillations without phase/rep validation ground truth.",
            "MediaPipe Pose works on 2D normalized coordinates; camera angle/occlusion reduces landmark visibility for some clips.",
        ],
    }
    REPORT_PATH.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(
        f"\nSelected model: {best_name}\n"
        f"Test clips: acc={test_clip_metrics['accuracy']} macro_f1={test_clip_metrics['macro_f1']}\n"
        f"Test exercises: acc={test_exercise_metrics['accuracy']} macro_f1={test_exercise_metrics['macro_f1']}\n"
        f"Motion-only baseline test clips: {baseline_clip}\n"
        f"Report: {REPORT_PATH}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
