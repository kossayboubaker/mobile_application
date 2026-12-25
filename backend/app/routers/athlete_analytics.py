"""Endpoints FastAPI — moteur analytique avancé (périodes, comparaisons, export CSV)."""

import csv
import io
from urllib.parse import quote

from fastapi import APIRouter, Depends, Request
from fastapi.responses import Response

from ..athlete import analytics_service
from ..security import require_user
from ..serialization import ok

router = APIRouter(tags=["athlete-analytics"])


@router.get("/athlete/analytics")
def read_analytics(request: Request, user: dict = Depends(require_user)):
    return ok(analytics_service.get_analytics(user, request.query_params))


@router.get("/athlete/analytics/export.csv")
def export_analytics_csv(request: Request, user: dict = Depends(require_user)):
    payload = analytics_service.get_analytics(user, request.query_params)
    range_info = payload["range"]
    buffer = io.StringIO()
    writer = csv.writer(buffer, delimiter=";")
    writer.writerow(["Sport Energy — Export analytique"])
    writer.writerow(["Période", range_info["label"]])
    writer.writerow(["Du", range_info["from"]])
    writer.writerow(["Au", range_info["to"]])
    writer.writerow([])
    writer.writerow(["Indicateur", "Valeur", "Unité", "Période précédente", "Variation %"])
    for kpi in payload["overview"]["kpis"]:
        writer.writerow(
            [
                kpi["label"],
                "" if kpi["value"] is None else kpi["value"],
                kpi["unit"],
                "" if kpi["previous"] is None else kpi["previous"],
                "" if kpi["deltaPercent"] is None else kpi["deltaPercent"],
            ]
        )
    writer.writerow([])
    writer.writerow(["Activités par semaine"])
    writer.writerow(["Début semaine", "Séances", "Minutes", "Calories"])
    for week in payload["training"]["weekly"]:
        writer.writerow([week["weekStart"], week["sessions"], week["minutes"], week["calories"]])
    writer.writerow([])
    writer.writerow(["Mesures de poids"])
    writer.writerow(["Date", "Poids (kg)"])
    for point in payload["body"]["weightSeries"]:
        writer.writerow([point["date"], point["value"]])
    writer.writerow([])
    writer.writerow(["Objectifs"])
    writer.writerow(["Titre", "Type", "Statut", "Progression (%)", "Date cible"])
    for goal in payload["goals"]["items"]:
        writer.writerow(
            [goal["title"], goal["typeLabel"], goal["effectiveStatus"], goal["progressPercent"], goal["targetDate"]]
        )
    writer.writerow([])
    writer.writerow(["Note", "Données réelles issues des historiques MongoDB — aucune valeur simulée."])
    filename = f"sport-energy-analytics-{range_info['from']}-{range_info['to']}.csv"
    headers = {"Content-Disposition": f"attachment; filename*=UTF-8''{quote(filename)}"}
    return Response(content="\ufeff" + buffer.getvalue(), media_type="text/csv; charset=utf-8", headers=headers)
