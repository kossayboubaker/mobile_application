"""Utilitaires communs du domaine Athlete (dates, erreurs Pydantic, ownership)."""

import math
import re
from datetime import date, datetime, timezone

from pydantic import ValidationError

from ..errors import ApiError

DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
ADMIN_ROLES = {"admin", "administrator", "superuser"}

FIELD_LABELS = {
    "nom": "nom",
    "prenom": "prénom",
    "birthDate": "date de naissance",
    "gender": "genre",
    "heightCm": "taille",
    "currentWeightKg": "poids actuel",
    "sportLevel": "niveau sportif",
    "experienceYears": "expérience sportive",
    "sportsPracticed": "sports pratiqués",
    "personalGoals": "objectifs personnels",
    "weeklyAvailability": "disponibilité hebdomadaire",
    "daysPerWeek": "jours par semaine",
    "minutesPerSession": "minutes par séance",
    "preferredDays": "jours préférés",
    "trainingPreferences": "préférences d'entraînement",
    "availableEquipment": "équipement disponible",
    "dietaryPreferences": "préférences alimentaires",
    "restrictions": "restrictions",
    "declaredInjuries": "blessures déclarées",
    "shareWithCoach": "partage avec le coach",
    "type": "type",
    "value": "valeur",
    "unit": "unité",
    "measuredDate": "date de mesure",
    "measuredAt": "horodatage de mesure",
    "source": "source",
    "validationStatus": "statut de validation",
    "notes": "notes",
    "values": "valeurs",
    "title": "titre",
    "description": "description",
    "startDate": "date de début",
    "targetDate": "date cible",
    "startValue": "valeur de départ",
    "targetValue": "valeur cible",
    "currentValue": "valeur actuelle",
    "status": "statut",
    "percent": "pourcentage",
    "date": "date",
    "note": "note",
    "durationMinutes": "durée",
    "performedAt": "date d'activité",
    "activityType": "type d'activité",
    "caloriesBurned": "calories",
    "intensity": "intensité",
}


def now_utc() -> datetime:
    return datetime.now(timezone.utc)


def today_utc() -> date:
    return datetime.now(timezone.utc).date()


def parse_iso_date(value, label: str = "date") -> date:
    """Parse strict YYYY-MM-DD ; lève ValueError avec un message français."""
    if isinstance(value, datetime):
        raise ValueError(f"{label} invalide (format attendu : AAAA-MM-JJ).")
    if isinstance(value, date):
        return value
    if not isinstance(value, str) or not DATE_RE.match(value.strip()):
        raise ValueError(f"{label} invalide (format attendu : AAAA-MM-JJ).")
    try:
        return date.fromisoformat(value.strip())
    except ValueError:
        raise ValueError(f"{label} invalide (format attendu : AAAA-MM-JJ).")


def parse_iso_datetime(value, label: str = "horodatage") -> datetime:
    if isinstance(value, datetime):
        dt = value
    elif isinstance(value, str):
        text = value.strip()
        if not text:
            raise ValueError(f"{label} invalide.")
        try:
            dt = datetime.fromisoformat(text.replace("Z", "+00:00"))
        except ValueError:
            raise ValueError(f"{label} invalide.")
    else:
        raise ValueError(f"{label} invalide.")
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def date_str(value) -> str | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return value.astimezone(timezone.utc).date().isoformat()
    if isinstance(value, date):
        return value.isoformat()
    return str(value)


def compute_age(birth_date: date | None, on_date: date | None = None) -> int | None:
    if birth_date is None:
        return None
    reference = on_date or today_utc()
    years = reference.year - birth_date.year
    if (reference.month, reference.day) < (birth_date.month, birth_date.day):
        years -= 1
    return years


def compute_bmi(height_cm, weight_kg) -> float | None:
    try:
        height = float(height_cm)
        weight = float(weight_kg)
    except (TypeError, ValueError):
        return None
    if not math.isfinite(height) or not math.isfinite(weight) or height <= 0 or weight <= 0:
        return None
    return round(weight / ((height / 100.0) ** 2), 1)


def bmi_interpretation(bmi, age_years: int | None) -> dict:
    """Interprétation IMC prudente avec limites explicites (jamais un diagnostic)."""
    limits = [
        "L'IMC ne distingue pas la masse musculaire de la masse grasse.",
        "Il est moins fiable chez les athlètes très musclés, les personnes âgées et pendant la grossesse.",
        "Les catégories adultes ci-dessous ne s'appliquent pas aux moins de 18 ans.",
    ]
    if bmi is None:
        return {"value": None, "category": None, "applicable": False, "limits": limits, "disclaimer": "IMC non calculable."}
    value = round(float(bmi), 1)
    if age_years is not None and age_years < 18:
        return {
            "value": value,
            "category": "Non interprété",
            "applicable": False,
            "limits": limits,
            "disclaimer": "Interprétation réservée aux adultes (18 ans et plus).",
        }
    if value < 18.5:
        category = "Sous-poids"
    elif value < 25:
        category = "Normal"
    elif value < 30:
        category = "Surpoids"
    else:
        category = "Obésité"
    return {
        "value": value,
        "category": category,
        "applicable": True,
        "limits": limits,
        "disclaimer": "Indicateur de dépistage, pas un diagnostic médical.",
    }


def clampi(value, low: int, high: int) -> int:
    return int(max(low, min(high, value)))


def round1(value: float) -> float:
    return round(float(value), 1)


def round2(value: float) -> float:
    return round(float(value), 2)


def is_admin(user: dict) -> bool:
    return str(user.get("role") or "").lower() in ADMIN_ROLES


def is_coach(user: dict) -> bool:
    return "coach" in str(user.get("role") or "").lower()


def user_id(user: dict) -> str:
    return str(user.get("idUtilisateur") or user.get("_id") or "")


def parse_model(model, data: dict):
    try:
        return model.model_validate(data)
    except ValidationError as exc:
        raise ApiError(400, _validation_message(exc))


def _validation_message(exc: ValidationError) -> str:
    errors = exc.errors()
    if not errors:
        return "Requête invalide."
    first = errors[0]
    loc = [str(part) for part in first.get("loc", ()) if str(part) not in ("values",)]
    field_name = next((part for part in reversed(loc) if part in FIELD_LABELS), loc[-1] if loc else "")
    label = FIELD_LABELS.get(field_name, field_name or "requête")
    msg = str(first.get("msg") or "")
    if "Date invalide" in msg or "invalide (format attendu" in msg:
        return f"Champ « {label} » : date invalide (format attendu : AAAA-MM-JJ)."
    if "Input should be" in msg or first.get("type", "").startswith("literal"):
        return f"Valeur invalide pour « {label} »."
    if "Number should be" in msg or first.get("type", "") in (
        "greater_than_equal",
        "less_than_equal",
        "greater_than",
        "less_than",
    ):
        return f"Valeur hors limites pour « {label} »."
    if first.get("type") in ("missing", "string_too_short", "too_short"):
        return f"Champ « {label} » requis ou incomplet."
    if first.get("type") in ("string_too_long", "too_long"):
        return f"Champ « {label} » trop long."
    return f"Champ « {label} » invalide."
