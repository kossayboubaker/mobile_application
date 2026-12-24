"""Interfaces de services IA futures — statut honnête « not_integrated ».

Aucun modèle n'est entraîné ni intégré en Phase 3. Ces interfaces définissent le contrat
(entrées requises, sorties attendues, statut) pour les futurs modules :
- AI Fitness Recommendation
- AI Nutrition Recommendation
- Computer Vision Assessment
- Predictive ML
- AI Coach

Tant qu'un service n'a pas de modèle réellement intégré et évalué, `status` reste
`not_integrated`, `run()` lève `ServiceNotIntegratedError` et aucun résultat n'est inventé.
"""

from abc import ABC, abstractmethod
from typing import Any


class ServiceNotIntegratedError(RuntimeError):
    def __init__(self, service: str):
        super().__init__(
            f"Service « {service} » non intégré : aucun modèle n'est disponible et aucune réponse simulée n'est produite."
        )
        self.service = service


class AiServiceInterface(ABC):
    key: str = ""
    label: str = ""
    description: str = ""
    status: str = "not_integrated"
    model: str | None = None
    required_data: list[str] = []
    expected_outputs: list[str] = []
    evaluation_data: list[str] = []

    def capabilities(self) -> dict:
        return {
            "service": self.key,
            "label": self.label,
            "description": self.description,
            "status": self.status,
            "integrated": self.status == "integrated",
            "model": self.model,
            "requiredData": list(self.required_data),
            "expectedOutputs": list(self.expected_outputs),
            "evaluationData": list(self.evaluation_data),
        }

    @abstractmethod
    def run(self, context: dict[str, Any]) -> dict:
        """Exécute le service lorsque qu'un modèle réel est intégré."""
        raise ServiceNotIntegratedError(self.key)


class FitnessRecommendationService(AiServiceInterface):
    key = "ai_fitness_recommendation"
    label = "Recommandation sportive IA"
    description = "Séances et charges personnalisées à partir du profil, des objectifs et de l'historique."
    required_data = [
        "athlete_profiles (niveau, expérience, disponibilité, équipement, blessures)",
        "fitness_goals (objectifs actifs)",
        "athlete_activity_history et sessions (fréquence, durée, RPE)",
        "exercises (catalogue, muscles, difficulté, équipement)",
        "athlete_assessments (classification courante)",
    ]
    expected_outputs = [
        "programme hebdomadaire structuré",
        "séances avec exercices, séries, répétitions et repos",
        "charge hebdomadaire progressive et adaptations",
        "justification et niveau de confiance",
    ]
    evaluation_data = [
        "jeux de profils simulés et réels anonymisés",
        "retours d'experts coach (pertinence, sécurité)",
        "taux d'adhérence et progression des objectifs",
    ]

    def run(self, context: dict[str, Any]) -> dict:
        super().run(context)


class NutritionRecommendationService(AiServiceInterface):
    key = "ai_nutrition_recommendation"
    label = "Recommandation nutritionnelle IA"
    description = "Apports et repas adaptés aux préférences, restrictions, objectifs et dépense."
    required_data = [
        "athlete_profiles (préférences alimentaires, restrictions, poids, taille)",
        "fitness_goals (perte/prise/gain, dates)",
        "meal_logs, foods (valeurs nutritionnelles), water_tracking",
        "athlete_activity_history (dépense estimée)",
        "données médicales autorisées explicitement par l'athlète",
    ]
    expected_outputs = [
        "cible énergétique et macronutriments",
        "plan de repas ou suggestions de repas compatibles",
        "alertes de restrictions et de carences potentielles",
        "avertissement de non-substitution à un avis médical",
    ]
    evaluation_data = [
        "validation par un nutritionniste diplômé",
        "rapport de conformité aux recommandations officielles",
        "suivi des objectifs de composition corporelle",
    ]

    def run(self, context: dict[str, Any]) -> dict:
        super().run(context)


class ComputerVisionAssessmentService(AiServiceInterface):
    key = "computer_vision_assessment"
    label = "Évaluation par vision par ordinateur"
    description = "Estimation encadrée de la posture, de la technique ou de la taille à partir d'images."
    required_data = [
        "specs CV existantes (data/processed/cv_exercise_specs.json, MediaPipe/MoveNet)",
        "images/vidéos consenties de l'athlète",
        "référentiel de calibration (taille déclarée, distance caméra)",
        "jeu annoté par des professionnels",
    ]
    expected_outputs = [
        "points articulaires et angles",
        "retours de posture et qualité d'exécution",
        "estimation labellisée « estimation » avec incertitude",
        "statut de confirmation utilisateur avant enregistrement comme mesure",
    ]
    evaluation_data = [
        "jeu de validation annoté (précision, rappel, erreur angulaire)",
        "tests inter-sujets et conditions de luminosité/angle",
        "comparaison avec mesures de référence (caméra validée)",
    ]

    def run(self, context: dict[str, Any]) -> dict:
        super().run(context)


class PredictiveMlService(AiServiceInterface):
    key = "predictive_ml"
    label = "Analyse prédictive ML"
    description = "Prédiction de tendances (poids, assiduité, risque de blessure) sans diagnostic médical."
    required_data = [
        "historique longitudinal body_measurements (plusieurs mois)",
        "athlete_activity_history et sessions",
        "fitness_goals et progression",
        "données démographiques du profil (âge, genre, niveau)",
        "rapport ML existant data/processed/ml_report.json comme point de départ",
    ]
    expected_outputs = [
        "trajectoire probable du poids/objectif avec intervalle de confiance",
        "probabilité d'assiduité hebdomadaire",
        "signaux faibles nécessitant une revue humaine",
    ]
    evaluation_data = [
        "découpage temporel train/validation/test sans fuite de données",
        "métriques MAE/RMSE et calibration",
        "étude de biais et explicabilité (feature importance)",
    ]

    def run(self, context: dict[str, Any]) -> dict:
        super().run(context)


class AiCoachService(AiServiceInterface):
    key = "ai_coach"
    label = "Coach IA conversationnel"
    description = "Assistant sportif s'appuyant uniquement sur des données réelles de l'athlète et des recommandations validées."
    required_data = [
        "profil, mesures, objectifs, classification et historique réels",
        "recommandations validées des services IA fitness/nutrition",
        "garde-fous médicaux et détection de situations à risque",
        "journal des requêtes et consentement utilisateur",
    ]
    expected_outputs = [
        "réponses explicatives citant les données utilisées",
        "actions proposées avec confirmation utilisateur",
        "refus explicite hors périmètre médical",
    ]
    evaluation_data = [
        "jeu d'évaluation de sécurité (refus, hallucinations, incitations dangereuses)",
        "revue humaine des réponses et traçabilité des sources",
        "taux d'erreur factuelle par rapport aux données stockées",
    ]

    def run(self, context: dict[str, Any]) -> dict:
        super().run(context)


SERVICES: tuple[AiServiceInterface, ...] = (
    FitnessRecommendationService(),
    NutritionRecommendationService(),
    ComputerVisionAssessmentService(),
    PredictiveMlService(),
    AiCoachService(),
)


def ai_capabilities() -> list[dict]:
    return [service.capabilities() for service in SERVICES]
