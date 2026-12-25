"""Schémas Pydantic de la Phase 3 (profil, mesures, objectifs, activité)."""

from __future__ import annotations

from datetime import date as DateType
from datetime import datetime
from typing import Annotated, Literal

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from .common import compute_age, parse_iso_date, parse_iso_datetime, today_utc

Gender = Literal["male", "female", "other", "prefer_not_to_say"]
SportLevel = Literal["beginner", "amateur", "intermediate", "advanced", "professional"]
GoalType = Literal[
    "weight_loss",
    "muscle_gain",
    "fat_loss",
    "strength",
    "endurance",
    "fitness_maintenance",
    "general_wellness",
]
DayKey = Literal["mon", "tue", "wed", "thu", "fri", "sat", "sun"]
MeasurementType = Literal[
    "weight",
    "height",
    "bmi",
    "waist",
    "chest",
    "arms",
    "thighs",
    "body_fat_percent",
    "muscle_mass",
]
MeasurementSource = Literal[
    "manual",
    "manual_correction",
    "camera_estimate_confirmed",
    "camera_estimate",
    "connected_device",
]
ValidationStatus = Literal["validated", "pending", "rejected"]
ActivityType = Literal["workout", "cardio", "strength", "mobility", "walk", "run", "cycle", "other"]
Intensity = Literal["light", "moderate", "vigorous"]

GENDER_ALIASES = {
    "male": "male",
    "homme": "male",
    "masculin": "male",
    "female": "female",
    "femme": "female",
    "féminin": "female",
    "feminin": "female",
    "other": "other",
    "autre": "other",
    "prefer_not_to_say": "prefer_not_to_say",
    "prefer not to say": "prefer_not_to_say",
    "non_precise": "prefer_not_to_say",
    "non précisé": "prefer_not_to_say",
    "non precise": "prefer_not_to_say",
}

GOAL_TYPE_ALIASES = {
    "weight_loss": "weight_loss",
    "weight loss": "weight_loss",
    "perte_de_poids": "weight_loss",
    "perte de poids": "weight_loss",
    "muscle_gain": "muscle_gain",
    "muscle gain": "muscle_gain",
    "prise_de_muscle": "muscle_gain",
    "prise de muscle": "muscle_gain",
    "fat_loss": "fat_loss",
    "fat loss": "fat_loss",
    "perte_de_gras": "fat_loss",
    "perte de gras": "fat_loss",
    "strength": "strength",
    "force": "strength",
    "endurance": "endurance",
    "fitness_maintenance": "fitness_maintenance",
    "fitness maintenance": "fitness_maintenance",
    "maintien_de_la_forme": "fitness_maintenance",
    "general_wellness": "general_wellness",
    "general wellness": "general_wellness",
    "bien_etre_general": "general_wellness",
    "bien-être général": "general_wellness",
}


def _norm_token(value, aliases: dict | None = None):
    if value is None:
        return None
    if isinstance(value, str):
        token = value.strip().lower().replace("-", "_").replace(" ", "_")
        token = token.replace("é", "e").replace("è", "e").replace("ê", "e")
        if aliases:
            raw = value.strip().lower()
            if raw in aliases:
                return aliases[raw]
            if token in aliases:
                return aliases[token]
        return token
    return value


def _norm_string_list(value, max_items: int, max_len: int, label: str):
    if value is None:
        return None
    if not isinstance(value, list):
        raise ValueError(f"« {label} » doit être une liste.")
    cleaned = []
    seen = set()
    for item in value:
        if item is None:
            continue
        if not isinstance(item, str):
            raise ValueError(f"« {label} » doit contenir du texte.")
        text = item.strip()
        if not text:
            continue
        if len(text) > max_len:
            raise ValueError(f"« {label} » : élément trop long (max {max_len} caractères).")
        key = text.lower()
        if key in seen:
            continue
        seen.add(key)
        cleaned.append(text)
    if len(cleaned) > max_items:
        raise ValueError(f"« {label} » : {max_items} éléments maximum.")
    return cleaned


class WeeklyAvailability(BaseModel):
    model_config = ConfigDict(extra="ignore")

    daysPerWeek: int = Field(ge=0, le=7)
    minutesPerSession: int = Field(ge=10, le=300)
    preferredDays: list[DayKey] = Field(default_factory=list, max_length=7)

    @field_validator("preferredDays", mode="before")
    @classmethod
    def _clean_days(cls, value):
        if value is None:
            return []
        if not isinstance(value, list):
            raise ValueError("« jours préférés » doit être une liste.")
        result = []
        for item in value:
            token = _norm_token(item)
            if token not in ("mon", "tue", "wed", "thu", "fri", "sat", "sun"):
                raise ValueError("Jour invalide (attendu : mon, tue, wed, thu, fri, sat, sun).")
            if token not in result:
                result.append(token)
        return result


class DeclaredInjury(BaseModel):
    model_config = ConfigDict(extra="ignore")

    zone: Annotated[str, Field(min_length=1, max_length=60)]
    description: Annotated[str | None, Field(max_length=200)] = None
    since: Annotated[str | None, Field(max_length=40)] = None

    @field_validator("zone", "description", "since", mode="before")
    @classmethod
    def _strip(cls, value):
        if value is None:
            return None
        if isinstance(value, str):
            text = value.strip()
            return text or None
        return value

    @field_validator("zone")
    @classmethod
    def _zone_required(cls, value):
        if not value:
            raise ValueError("Zone de blessure requise.")
        return value


class AthleteProfilePayload(BaseModel):
    model_config = ConfigDict(extra="ignore")

    nom: Annotated[str | None, Field(min_length=1, max_length=80)] = None
    prenom: Annotated[str | None, Field(min_length=1, max_length=80)] = None
    birthDate: DateType | None = None
    gender: Gender | None = None
    heightCm: Annotated[float | None, Field(ge=50, le=280, allow_inf_nan=False)] = None
    currentWeightKg: Annotated[float | None, Field(ge=2, le=650, allow_inf_nan=False)] = None
    sportLevel: SportLevel | None = None
    experienceYears: Annotated[float | None, Field(ge=0, le=70, allow_inf_nan=False)] = None
    sportsPracticed: list[Annotated[str, Field(min_length=1, max_length=60)]] | None = None
    personalGoals: list[GoalType] | None = None
    weeklyAvailability: WeeklyAvailability | None = None
    trainingPreferences: list[Annotated[str, Field(min_length=1, max_length=60)]] | None = None
    availableEquipment: list[Annotated[str, Field(min_length=1, max_length=60)]] | None = None
    dietaryPreferences: list[Annotated[str, Field(min_length=1, max_length=60)]] | None = None
    restrictions: list[Annotated[str, Field(min_length=1, max_length=120)]] | None = None
    declaredInjuries: list[DeclaredInjury] | None = None
    shareWithCoach: bool | None = None

    @field_validator("nom", "prenom", mode="before")
    @classmethod
    def _strip_name(cls, value):
        if value is None:
            return None
        if isinstance(value, str):
            return value.strip()
        return value

    @field_validator("birthDate", mode="before")
    @classmethod
    def _parse_birth(cls, value):
        if value is None or value == "":
            return None
        return parse_iso_date(value, "date de naissance")

    @field_validator("birthDate")
    @classmethod
    def _check_birth(cls, value: DateType | None):
        if value is None:
            return value
        today = today_utc()
        if value > today:
            raise ValueError("La date de naissance ne peut pas être dans le futur.")
        age = compute_age(value, today)
        if age is None or age < 5 or age > 120:
            raise ValueError("Âge invalide : la date de naissance doit correspondre à un âge entre 5 et 120 ans.")
        return value

    @field_validator("gender", mode="before")
    @classmethod
    def _norm_gender(cls, value):
        return _norm_token(value, GENDER_ALIASES)

    @field_validator("sportLevel", mode="before")
    @classmethod
    def _norm_level(cls, value):
        if value is None or value == "":
            return None
        token = _norm_token(value)
        aliases = {
            "beginner": "beginner",
            "debutant": "beginner",
            "débutant": "beginner",
            "amateur": "amateur",
            "intermediate": "intermediate",
            "intermediaire": "intermediate",
            "intermédiaire": "intermediate",
            "advanced": "advanced",
            "avance": "advanced",
            "avancé": "advanced",
            "professional": "professional",
            "professionnel": "professional",
        }
        raw = str(value).strip().lower()
        return aliases.get(raw) or aliases.get(token) or token

    @field_validator("sportsPracticed", mode="before")
    @classmethod
    def _clean_sports(cls, value):
        return _norm_string_list(value, 10, 60, "sports pratiqués")

    @field_validator("trainingPreferences", mode="before")
    @classmethod
    def _clean_training(cls, value):
        return _norm_string_list(value, 15, 60, "préférences d'entraînement")

    @field_validator("availableEquipment", mode="before")
    @classmethod
    def _clean_equipment(cls, value):
        return _norm_string_list(value, 15, 60, "équipement disponible")

    @field_validator("dietaryPreferences", mode="before")
    @classmethod
    def _clean_diet(cls, value):
        return _norm_string_list(value, 15, 60, "préférences alimentaires")

    @field_validator("restrictions", mode="before")
    @classmethod
    def _clean_restrictions(cls, value):
        return _norm_string_list(value, 20, 120, "restrictions")

    @field_validator("personalGoals", mode="before")
    @classmethod
    def _clean_goals(cls, value):
        if value is None:
            return None
        if not isinstance(value, list):
            raise ValueError("« objectifs personnels » doit être une liste.")
        result = []
        for item in value:
            token = _norm_token(item, GOAL_TYPE_ALIASES)
            if token not in (
                "weight_loss",
                "muscle_gain",
                "fat_loss",
                "strength",
                "endurance",
                "fitness_maintenance",
                "general_wellness",
            ):
                raise ValueError("Type d'objectif invalide.")
            if token not in result:
                result.append(token)
        if len(result) > 7:
            raise ValueError("7 objectifs personnels maximum.")
        return result


class MeasurementCreate(BaseModel):
    model_config = ConfigDict(extra="ignore")

    type: Literal["weight", "height", "waist", "chest", "arms", "thighs", "body_fat_percent", "muscle_mass"]
    value: Annotated[float, Field(allow_inf_nan=False)]
    unit: Annotated[str | None, Field(max_length=10)] = None
    measuredDate: DateType | None = None
    measuredAt: datetime | None = None
    source: MeasurementSource = "manual"
    validationStatus: ValidationStatus | None = None
    deviceId: Annotated[str | None, Field(max_length=80)] = None
    notes: Annotated[str | None, Field(max_length=200)] = None

    @field_validator("type", mode="before")
    @classmethod
    def _norm_type(cls, value):
        return _norm_token(value)

    @field_validator("source", mode="before")
    @classmethod
    def _norm_source(cls, value):
        if value is None or value == "":
            return "manual"
        return _norm_token(value)

    @field_validator("measuredDate", mode="before")
    @classmethod
    def _parse_measured_date(cls, value):
        if value is None or value == "":
            return None
        parsed = parse_iso_date(value, "date de mesure")
        if parsed > today_utc():
            raise ValueError("La date de mesure ne peut pas être dans le futur.")
        return parsed

    @field_validator("measuredAt", mode="before")
    @classmethod
    def _parse_measured_at(cls, value):
        if value is None or value == "":
            return None
        return parse_iso_datetime(value, "horodatage de mesure")


class BatchValues(BaseModel):
    model_config = ConfigDict(extra="ignore")

    weightKg: Annotated[float | None, Field(allow_inf_nan=False)] = None
    heightCm: Annotated[float | None, Field(allow_inf_nan=False)] = None
    waistCm: Annotated[float | None, Field(allow_inf_nan=False)] = None
    chestCm: Annotated[float | None, Field(allow_inf_nan=False)] = None
    armsCm: Annotated[float | None, Field(allow_inf_nan=False)] = None
    thighsCm: Annotated[float | None, Field(allow_inf_nan=False)] = None
    bodyFatPercent: Annotated[float | None, Field(allow_inf_nan=False)] = None
    muscleMassKg: Annotated[float | None, Field(allow_inf_nan=False)] = None

    @model_validator(mode="after")
    def _at_least_one(self):
        values = [
            self.weightKg,
            self.heightCm,
            self.waistCm,
            self.chestCm,
            self.armsCm,
            self.thighsCm,
            self.bodyFatPercent,
            self.muscleMassKg,
        ]
        if all(item is None for item in values):
            raise ValueError("Au moins une valeur de mesure est requise.")
        return self


class MeasurementBatchCreate(BaseModel):
    model_config = ConfigDict(extra="ignore")

    measuredDate: DateType | None = None
    measuredAt: datetime | None = None
    source: MeasurementSource = "manual"
    notes: Annotated[str | None, Field(max_length=200)] = None
    deviceId: Annotated[str | None, Field(max_length=80)] = None
    values: BatchValues

    @field_validator("source", mode="before")
    @classmethod
    def _norm_source(cls, value):
        if value is None or value == "":
            return "manual"
        return _norm_token(value)

    @field_validator("measuredDate", mode="before")
    @classmethod
    def _parse_measured_date(cls, value):
        if value is None or value == "":
            return None
        parsed = parse_iso_date(value, "date de mesure")
        if parsed > today_utc():
            raise ValueError("La date de mesure ne peut pas être dans le futur.")
        return parsed

    @field_validator("measuredAt", mode="before")
    @classmethod
    def _parse_measured_at(cls, value):
        if value is None or value == "":
            return None
        return parse_iso_datetime(value, "horodatage de mesure")


class GoalCreate(BaseModel):
    model_config = ConfigDict(extra="ignore")

    type: GoalType
    title: Annotated[str, Field(min_length=1, max_length=100)]
    description: Annotated[str | None, Field(max_length=500)] = None
    startDate: DateType | None = None
    targetDate: DateType
    startValue: Annotated[float | None, Field(allow_inf_nan=False)] = None
    targetValue: Annotated[float | None, Field(allow_inf_nan=False)] = None
    unit: Annotated[str | None, Field(max_length=20)] = None

    @field_validator("type", mode="before")
    @classmethod
    def _norm_goal_type(cls, value):
        return _norm_token(value, GOAL_TYPE_ALIASES)

    @field_validator("title", "description", mode="before")
    @classmethod
    def _strip_text(cls, value):
        if value is None:
            return None
        if isinstance(value, str):
            return value.strip() or None
        return value

    @field_validator("startDate", "targetDate", mode="before")
    @classmethod
    def _parse_dates(cls, value, info):
        if value is None or value == "":
            return None
        label = "date de début" if info.field_name == "startDate" else "date cible"
        return parse_iso_date(value, label)


class GoalUpdate(BaseModel):
    model_config = ConfigDict(extra="ignore")

    title: Annotated[str | None, Field(min_length=1, max_length=100)] = None
    description: Annotated[str | None, Field(max_length=500)] = None
    targetDate: DateType | None = None
    startValue: Annotated[float | None, Field(allow_inf_nan=False)] = None
    targetValue: Annotated[float | None, Field(allow_inf_nan=False)] = None
    unit: Annotated[str | None, Field(max_length=20)] = None
    status: Literal["active", "paused", "cancelled"] | None = None

    @field_validator("title", "description", mode="before")
    @classmethod
    def _strip_text(cls, value):
        if value is None:
            return None
        if isinstance(value, str):
            return value.strip() or None
        return value

    @field_validator("targetDate", mode="before")
    @classmethod
    def _parse_target(cls, value):
        if value is None or value == "":
            return None
        return parse_iso_date(value, "date cible")

    @field_validator("status", mode="before")
    @classmethod
    def _norm_status(cls, value):
        return _norm_token(value)


class GoalProgressCreate(BaseModel):
    model_config = ConfigDict(extra="ignore")

    value: Annotated[float | None, Field(allow_inf_nan=False)] = None
    percent: Annotated[float | None, Field(ge=0, le=100, allow_inf_nan=False)] = None
    date: DateType | None = None
    note: Annotated[str | None, Field(max_length=300)] = None

    @field_validator("date", mode="before")
    @classmethod
    def _parse_date(cls, value):
        if value is None or value == "":
            return None
        parsed = parse_iso_date(value, "date")
        if parsed > today_utc():
            raise ValueError("La date de progression ne peut pas être dans le futur.")
        return parsed

    @field_validator("note", mode="before")
    @classmethod
    def _strip_note(cls, value):
        if isinstance(value, str):
            return value.strip() or None
        return value

    @model_validator(mode="after")
    def _need_value_or_percent(self):
        if self.value is None and self.percent is None:
            raise ValueError("Valeur ou pourcentage requis.")
        return self


class ActivityCreate(BaseModel):
    model_config = ConfigDict(extra="ignore")

    activityType: ActivityType = "workout"
    performedAt: datetime | None = None
    durationMinutes: Annotated[float, Field(ge=0, le=600, allow_inf_nan=False)] = 0
    caloriesBurned: Annotated[float | None, Field(ge=0, le=10000, allow_inf_nan=False)] = None
    intensity: Intensity | None = None
    muscleGroups: list[Annotated[str, Field(min_length=1, max_length=50)]] | None = None
    notes: Annotated[str | None, Field(max_length=300)] = None

    @field_validator("activityType", "intensity", mode="before")
    @classmethod
    def _norm_tokens(cls, value):
        if value is None or value == "":
            return None if value == "" else value
        return _norm_token(value)

    @field_validator("performedAt", mode="before")
    @classmethod
    def _parse_performed(cls, value):
        if value is None or value == "":
            return None
        return parse_iso_datetime(value, "date d'activité")

    @field_validator("muscleGroups", mode="before")
    @classmethod
    def _clean_groups(cls, value):
        return _norm_string_list(value, 12, 50, "groupes musculaires")


class ProgramActivate(BaseModel):
    """Activation explicite (validation humaine) d'un programme généré."""

    model_config = ConfigDict(extra="ignore")

    label: Annotated[str | None, Field(max_length=80)] = None
    note: Annotated[str | None, Field(max_length=500)] = None

    @field_validator("label", "note", mode="before")
    @classmethod
    def _strip(cls, value):
        if isinstance(value, str):
            return value.strip() or None
        return value
