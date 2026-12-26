#!/usr/bin/env python3
"""Génère le catalogue SPORT ENERGY destiné aux utilisateurs.

Produit `book_catalogue/SPORT_ENERGY_Catalogue_2026.pdf` : catalogue A4 portrait
professionnel, construit à partir de la palette et des polices officielles du
projet (charbon #111820, gris acier #26323B, blanc cassé #F3F5F6, vert
électrique #D9FF3F ; SpaceGrotesk + PlusJakartaSans).

Aucune photo tierce n'est embarquée : le catalogue s'appuie sur une mise en page
graphique et typographique (choix volontaire pour respecter les droits d'auteur,
cf. docs/media/IMAGE_SOURCES_AND_LICENSES.md).

Le document est destiné aux utilisateurs : il ne contient AUCUNE mention
technique de développement (pas de nom de framework, d'API ou de stockage).
Contenu éditorial détaillé : docs/catalog/SPORT_ENERGY_CATALOGUE_CONTENT.md.

Exécution : python3 scripts/build_catalogue_pdf.py
"""

from pathlib import Path

from reportlab.lib.colors import HexColor
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "book_catalogue" / "SPORT_ENERGY_Catalogue_2026.pdf"

CHARCOAL = HexColor("#111820")
STEEL = HexColor("#26323B")
OFFWHITE = HexColor("#F3F5F6")
LIME = HexColor("#D9FF3F")
MUTED = HexColor("#9BA6AD")

W, H = A4
MARGIN = 56
CONTENT_W = W - 2 * MARGIN

pdfmetrics.registerFont(TTFont("SG", str(ROOT / "assets" / "fonts" / "SpaceGrotesk.ttf")))
pdfmetrics.registerFont(TTFont("PJS", str(ROOT / "assets" / "fonts" / "PlusJakartaSans.ttf")))


def wrap(text, font, size, max_width):
    words = text.split()
    lines, current = [], ""
    for word in words:
        candidate = f"{current} {word}".strip()
        if pdfmetrics.stringWidth(candidate, font, size) <= max_width:
            current = candidate
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def paragraph(c, text, x, y, font, size, leading, color=CHARCOAL, max_width=CONTENT_W):
    c.setFillColor(color)
    c.setFont(font, size)
    for line in wrap(text, font, size, max_width):
        c.drawString(x, y, line)
        y -= leading
    return y


def fill_bg(c, color=OFFWHITE):
    c.setFillColor(color)
    c.rect(0, 0, W, H, stroke=0, fill=1)


def header(c, number, title):
    c.setFillColor(CHARCOAL)
    c.rect(0, H - 92, W, 92, stroke=0, fill=1)
    c.setFillColor(LIME)
    c.setFont("SG", 26)
    c.drawString(MARGIN, H - 60, number)
    c.setFillColor(OFFWHITE)
    c.setFont("SG", 20)
    c.drawString(MARGIN + 46, H - 58, title)
    c.setFillColor(LIME)
    c.rect(MARGIN, H - 74, CONTENT_W, 1.4, stroke=0, fill=1)


def footer(c, page):
    c.setFillColor(MUTED)
    c.setFont("PJS", 8)
    c.drawString(MARGIN, 30, "SPORT ENERGY — Catalogue officiel")
    c.drawRightString(W - MARGIN, 30, f"{page:02d}")
    c.setFillColor(LIME)
    c.rect(MARGIN, 42, CONTENT_W, 0.8, stroke=0, fill=1)


def bullets(c, items, y, title_color=STEEL):
    for head, body in items:
        c.setFillColor(title_color)
        c.setFont("SG", 12.5)
        c.drawString(MARGIN, y, head)
        y -= 16
        y = paragraph(c, body, MARGIN, y, "PJS", 10, 14, CHARCOAL)
        y -= 12
    return y


def cover(c):
    fill_bg(c, CHARCOAL)
    c.setFillColor(LIME)
    c.rect(0, H - 12, W, 12, stroke=0, fill=1)
    c.setFillColor(LIME)
    c.setFont("SG", 15)
    c.drawString(MARGIN, H - 90, "SPORT ENERGY")
    c.setFillColor(OFFWHITE)
    c.setFont("SG", 44)
    c.drawString(MARGIN, H - 150, "CATALOGUE")
    c.drawString(MARGIN, H - 200, "OFFICIEL")
    c.setFillColor(LIME)
    c.rect(MARGIN, H - 226, 120, 4, stroke=0, fill=1)
    c.setFillColor(OFFWHITE)
    c.setFont("PJS", 15)
    c.drawString(MARGIN, H - 264, "Train smarter. Get stronger.")
    c.setFillColor(MUTED)
    y = paragraph(
        c,
        "Équipements · Exercices · Programmes · Conseils. "
        "Le guide de référence qui accompagne votre progression, du premier "
        "échauffement au dernier objectif atteint.",
        MARGIN,
        H - 320,
        "PJS",
        11,
        16,
        MUTED,
        CONTENT_W * 0.7,
    )
    c.setFillColor(LIME)
    c.rect(MARGIN, 150, CONTENT_W, 1, stroke=0, fill=1)
    c.setFillColor(OFFWHITE)
    c.setFont("SG", 12)
    c.drawString(MARGIN, 122, "ÉDITION 2026")
    c.setFillColor(MUTED)
    c.setFont("PJS", 10)
    c.drawString(MARGIN, 104, "Marque & guide d'utilisation")


def page_sommaire(c):
    fill_bg(c)
    header(c, "—", "Sommaire")
    entries = [
        ("01", "Notre univers", "Promesse, signature et personnalité"),
        ("02", "Équipements", "Familles de matériel et fiches d'usage"),
        ("03", "Exercices & anatomie", "Structure de fiche et catégories musculaires"),
        ("04", "Programmes & progression", "Objectifs, niveaux et personnalisation"),
        ("05", "Bibliothèque vidéo & conseils", "Contenus courts et pédagogiques"),
        ("06", "Direction artistique", "Palette, typographie et style visuel"),
    ]
    y = H - 170
    for num, title, sub in entries:
        c.setFillColor(LIME)
        c.setFont("SG", 22)
        c.drawString(MARGIN, y, num)
        c.setFillColor(CHARCOAL)
        c.setFont("SG", 16)
        c.drawString(MARGIN + 56, y, title)
        c.setFillColor(MUTED)
        c.setFont("PJS", 10)
        c.drawString(MARGIN + 56, y - 16, sub)
        c.setStrokeColor(OFFWHITE)
        c.line(MARGIN, y - 30, W - MARGIN, y - 30)
        y -= 78
    footer(c, 2)


def page_univers(c):
    fill_bg(c)
    header(c, "01", "Notre univers")
    y = H - 150
    y = bullets(
        c,
        [
            ("Une promesse simple", "Rendre le fitness plus accessible grâce à des contenus clairs, des exercices guidés, des équipements bien présentés et des programmes adaptés à chacun."),
            ("Une signature", "Train smarter. Get stronger. — s'entraîner intelligemment pour progresser durablement, sans promesse irréaliste."),
            ("Une personnalité", "Énergique, moderne, motivante, précise et inclusive. Le ton reste encourageant et respectueux du rythme de chaque pratiquant."),
            ("Un compagnon de progression", "Découvrir, apprendre, s'entraîner et suivre ses objectifs depuis un espace unique, cohérent et lisible."),
        ],
        y,
    )
    c.setFillColor(LIME)
    c.rect(MARGIN, y - 6, 60, 3, stroke=0, fill=1)
    footer(c, 3)


def page_equipements(c):
    fill_bg(c)
    header(c, "02", "Équipements")
    y = H - 148
    y = paragraph(
        c,
        "Une bibliothèque organisée par familles de matériel. Chaque fiche aide à "
        "comprendre l'usage, les réglages et les précautions, pour une pratique sûre "
        "et efficace.",
        MARGIN,
        y,
        "PJS",
        10.5,
        15,
        STEEL,
    )
    y -= 16
    families = [
        ("Cardio", "Tapis de course, vélo droit, vélo elliptique, rameur et vélo indoor. Objectif, muscles sollicités, intensité, réglages et sécurité."),
        ("Musculation guidée", "Presse à jambes, chest press, tirage vertical, leg extension, leg curl, poulie et machines multifonctions."),
        ("Poids libres", "Haltères, barres, disques, kettlebells, bancs et racks. Plages de charge et usages indiqués lorsqu'ils sont confirmés."),
        ("Functional training", "Battle ropes, medicine balls, bandes élastiques, boxes pliométriques, TRX et accessoires de mobilité."),
    ]
    for name, desc in families:
        c.setFillColor(CHARCOAL)
        c.roundRect(MARGIN, y - 74, CONTENT_W, 74, 8, stroke=0, fill=1)
        c.setFillColor(LIME)
        c.roundRect(MARGIN, y - 8, 4, 60, 2, stroke=0, fill=1)
        c.setFillColor(LIME)
        c.setFont("SG", 14)
        c.drawString(MARGIN + 20, y - 30, name)
        paragraph(c, desc, MARGIN + 20, y - 50, "PJS", 9.5, 13, OFFWHITE, CONTENT_W - 40)
        y -= 90
    c.setFillColor(STEEL)
    c.setFont("PJS", 9)
    c.drawString(MARGIN, y - 4, "Chaque fiche équipement décrit l'usage, les réglages et les précautions d'utilisation.")
    footer(c, 4)


def page_exercices(c):
    fill_bg(c)
    header(c, "03", "Exercices & anatomie")
    y = H - 150
    y = paragraph(
        c,
        "Chaque exercice dispose d'une fiche cohérente, accessible depuis la recherche, "
        "les groupes musculaires ou une fiche équipement.",
        MARGIN,
        y,
        "PJS",
        10.5,
        15,
        STEEL,
    )
    y -= 18
    y = bullets(
        c,
        [
            ("Structure de fiche", "Nom · niveau · groupe musculaire principal · muscles secondaires · matériel · position de départ · exécution étape par étape · respiration · erreurs fréquentes · variantes · précautions."),
            ("Démonstration animée", "Chaque fiche peut afficher une courte vidéo de démonstration, avec lecture, pause, reprise et mode plein écran."),
            ("Filtres utiles", "Par muscle, équipement, difficulté, objectif, durée et matériel disponible."),
        ],
        y,
    )
    c.setFillColor(CHARCOAL)
    c.setFont("SG", 13)
    c.drawString(MARGIN, y + 2, "Catégories musculaires")
    y -= 22
    muscles = ["Pectoraux", "Dos", "Épaules", "Biceps", "Triceps", "Avant-bras",
               "Abdominaux", "Fessiers", "Quadriceps", "Ischio-jambiers", "Mollets", "Corps entier"]
    x = MARGIN
    row_y = y
    for muscle in muscles:
        w = pdfmetrics.stringWidth(muscle, "PJS", 9.5) + 20
        if x + w > W - MARGIN:
            x = MARGIN
            row_y -= 30
        c.setFillColor(STEEL)
        c.roundRect(x, row_y - 18, w, 22, 11, stroke=0, fill=1)
        c.setFillColor(OFFWHITE)
        c.setFont("PJS", 9.5)
        c.drawString(x + 10, row_y - 11, muscle)
        x += w + 8
    footer(c, 5)


def page_programmes(c):
    fill_bg(c)
    header(c, "04", "Programmes & progression")
    y = H - 150
    y = paragraph(
        c,
        "Le catalogue ne se limite pas à montrer des exercices : il aide à construire "
        "une routine adaptée au niveau et aux objectifs de chacun.",
        MARGIN,
        y,
        "PJS",
        10.5,
        15,
        STEEL,
    )
    y -= 20
    bullets(
        c,
        [
            ("Objectifs", "Force, hypertrophie, endurance, remise en forme, mobilité et condition physique générale."),
            ("Niveaux", "Débutant, intermédiaire et avancé. Volumes, charges et progressions restent configurables, jamais imposés."),
            ("Fiche programme", "Nom, objectif, durée, fréquence hebdomadaire, séances, exercices, séries, répétitions, repos, consignes et suivi de progression."),
            ("Personnalisation", "Choisir son niveau, son objectif, le matériel disponible et le nombre de séances par semaine."),
            ("Sécurité", "Rappel de technique, d'échauffement et d'adaptation à ses capacités. Aucune prescription médicale personnalisée."),
        ],
        y,
    )
    footer(c, 6)


def page_videos(c):
    fill_bg(c)
    header(c, "05", "Bibliothèque vidéo & conseils")
    y = H - 150
    y = paragraph(
        c,
        "Un espace de contenus courts et pratiques pour apprendre les mouvements et "
        "améliorer la qualité des séances.",
        MARGIN,
        y,
        "PJS",
        10.5,
        15,
        STEEL,
    )
    y -= 20
    y = bullets(
        c,
        [
            ("Vidéothèque", "Tutoriels par exercice, démonstrations d'équipements, échauffements, mobilité et séances guidées."),
            ("Nutrition & récupération", "Contenus généraux sur l'hydratation, les habitudes alimentaires, le sommeil et la récupération, avec une approche informative."),
            ("Communauté", "Conseils, nouveautés, défis et contenus partagés, dans le respect des droits d'auteur et des règles de modération."),
        ],
        y,
    )
    c.setFillColor(LIME)
    c.roundRect(MARGIN, y - 54, CONTENT_W, 48, 8, stroke=0, fill=1)
    c.setFillColor(CHARCOAL)
    c.setFont("SG", 12)
    c.drawString(MARGIN + 16, y - 26, "Regarder, comprendre, reproduire.")
    c.setFont("PJS", 9.5)
    c.drawString(MARGIN + 16, y - 42, "Chaque démonstration est pensée pour être claire sur mobile.")
    footer(c, 7)


def page_da(c):
    fill_bg(c)
    header(c, "06", "Direction artistique")
    y = H - 150
    y = paragraph(
        c,
        "Un contraste fort et une hiérarchie visuelle simple, cohérents à l'écran "
        "comme sur papier.",
        MARGIN,
        y,
        "PJS",
        10.5,
        15,
        STEEL,
    )
    y -= 24
    c.setFillColor(CHARCOAL)
    c.setFont("SG", 13)
    c.drawString(MARGIN, y, "Palette")
    y -= 46
    swatches = [
        ("Charbon", "#111820", CHARCOAL),
        ("Gris acier", "#26323B", STEEL),
        ("Blanc cassé", "#F3F5F6", OFFWHITE),
        ("Vert électrique", "#D9FF3F", LIME),
    ]
    x = MARGIN
    for label, code, color in swatches:
        c.setFillColor(color)
        c.setStrokeColor(MUTED)
        c.roundRect(x, y, 110, 60, 8, stroke=1, fill=1)
        c.setFillColor(CHARCOAL if color != CHARCOAL else OFFWHITE)
        c.setFont("PJS", 9)
        c.drawString(x, y - 14, label)
        c.setFillColor(MUTED)
        c.setFont("PJS", 8)
        c.drawString(x, y - 26, code)
        x += 120
    y -= 90
    y = bullets(
        c,
        [
            ("Typographie", "Titres condensés et affirmés ; textes descriptifs très lisibles. Polices sous licence compatible avec la distribution."),
            ("Style visuel", "Graphismes nets, accent vert réservé aux actions et éléments importants, contrastes élevés."),
            ("Format", "A4 portrait : couverture forte, sommaire, fiches aérées et numérotation continue."),
        ],
        y,
    )
    c.setFillColor(LIME)
    c.rect(MARGIN, y - 4, 60, 3, stroke=0, fill=1)
    footer(c, 8)


def build():
    c = canvas.Canvas(str(OUT), pagesize=A4)
    c.setTitle("SPORT ENERGY — Catalogue officiel 2026")
    c.setAuthor("SPORT ENERGY")
    c.setSubject("Catalogue officiel : équipements, exercices, programmes et conseils")
    cover(c)
    c.showPage()
    page_sommaire(c)
    c.showPage()
    page_univers(c)
    c.showPage()
    page_equipements(c)
    c.showPage()
    page_exercices(c)
    c.showPage()
    page_programmes(c)
    c.showPage()
    page_videos(c)
    c.showPage()
    page_da(c)
    c.showPage()
    c.save()
    print(f"Catalogue généré : {OUT.relative_to(ROOT)} ({OUT.stat().st_size} octets)")


if __name__ == "__main__":
    build()
