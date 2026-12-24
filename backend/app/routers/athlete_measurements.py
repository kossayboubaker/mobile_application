"""Endpoints FastAPI — Body Progress Tracking (Phase 3, Étape 2)."""

from fastapi import APIRouter, Depends, Request

from ..athlete import measurements_service
from ..athlete.common import parse_model
from ..athlete.schemas import MeasurementBatchCreate, MeasurementCreate
from ..security import require_user
from ..serialization import ok, read_json_body

router = APIRouter(tags=["athlete-measurements"])


@router.post("/athlete/measurements")
async def add_measurement(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(MeasurementCreate, body)
    return ok(measurements_service.create_measurement(user, payload), status_code=201)


@router.post("/athlete/measurements/batch")
async def add_measurement_batch(request: Request, user: dict = Depends(require_user)):
    body = await read_json_body(request)
    payload = parse_model(MeasurementBatchCreate, body)
    return ok(measurements_service.create_batch(user, payload), status_code=201)


@router.get("/athlete/measurements")
def read_measurements(request: Request, user: dict = Depends(require_user)):
    return ok(measurements_service.list_measurements(user, request.query_params))


@router.get("/athlete/measurements/latest")
def read_latest_measurements(user: dict = Depends(require_user)):
    return ok(measurements_service.latest_summary(user))


@router.get("/athlete/measurements/series")
def read_measurement_series(request: Request, user: dict = Depends(require_user)):
    return ok(measurements_service.get_series(user, request.query_params))


@router.delete("/athlete/measurements/{measurement_id}")
def remove_measurement(measurement_id: str, user: dict = Depends(require_user)):
    return ok(measurements_service.delete_measurement(user, measurement_id))
