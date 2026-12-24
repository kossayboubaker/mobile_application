import json

from fastapi import APIRouter, Depends
from fastapi.responses import JSONResponse

from ..config import DATA_DIR
from ..errors import ApiError
from ..security import require_roles

router = APIRouter(tags=["admin"])

admin_dependency = require_roles("Administrator", "Admin", "Superuser")


def read_ml_report() -> dict | None:
    try:
        report_path = DATA_DIR / "processed" / "ml_report.json"
        if not report_path.exists():
            return None
        return json.loads(report_path.read_text(encoding="utf-8"))
    except Exception:
        return None


def ml_summary() -> dict:
    report = read_ml_report()
    if not report:
        return {"available": False}
    return {
        "available": True,
        "model": report.get("model_selected"),
        "labels": report.get("labels"),
        "clips_total": (report.get("dataset") or {}).get("clips_total", 0),
        "test_clip_accuracy": (report.get("test_clip_level") or {}).get("accuracy"),
        "test_clip_macro_f1": (report.get("test_clip_level") or {}).get("macro_f1"),
        "test_exercise_accuracy": (report.get("test_exercise_level") or {}).get("accuracy"),
        "test_exercise_macro_f1": (report.get("test_exercise_level") or {}).get("macro_f1"),
    }


@router.get("/ml/report")
def ml_report(user: dict = Depends(admin_dependency)):
    report = read_ml_report()
    if not report:
        raise ApiError(404, "Rapport ML introuvable.")
    return JSONResponse(content=report)
