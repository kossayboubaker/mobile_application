"""Inventaire en lecture seule des médias de ``fitness_gym_works/``.

Parcourt le dossier fourni par l'utilisateur, sonde chaque fichier avec
``ffprobe`` (durée, résolution, codec, images/s) et calcule un SHA-256 pour
détecter les doublons exacts. N'écrit ni ne déplace aucun original.

Sorties :
  * ``docs/media/fitness_gym_works_inventory.json`` (données brutes)
  * ``docs/media/fitness_gym_works_inventory.md``   (rapport lisible)

Usage :
  python scripts/media_inventory.py
"""

from __future__ import annotations

import hashlib
import json
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]
SOURCE_DIR = REPO_ROOT / "fitness_gym_works"
OUT_DIR = REPO_ROOT / "docs" / "media"

VIDEO_EXTS = {".mp4", ".mov", ".m4v", ".webm", ".mkv"}
IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp", ".jfif"}
GIF_EXTS = {".gif"}
MEDIA_EXTS = VIDEO_EXTS | IMAGE_EXTS | GIF_EXTS

# Orientation déduite du ratio largeur/hauteur.
def _orientation(width: int | None, height: int | None) -> str:
    if not width or not height:
        return "inconnue"
    if width == height:
        return "carree"
    return "paysage" if width > height else "portrait"


def _kind(ext: str) -> str:
    if ext in VIDEO_EXTS:
        return "video"
    if ext in GIF_EXTS:
        return "gif"
    if ext in IMAGE_EXTS:
        return "image"
    return "autre"


def _sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _probe(path: Path) -> dict:
    """Sonde un fichier via ffprobe ; renvoie les métadonnées de flux vidéo."""
    ffprobe = shutil.which("ffprobe")
    if ffprobe is None:
        return {"readable": None, "probeError": "ffprobe_indisponible"}
    cmd = [
        ffprobe,
        "-v",
        "error",
        "-select_streams",
        "v:0",
        "-show_entries",
        "stream=width,height,codec_name,duration,r_frame_rate,nb_frames",
        "-of",
        "json",
        str(path),
    ]
    try:
        raw = subprocess.run(
            cmd, capture_output=True, text=True, timeout=60, check=False
        )
    except (OSError, subprocess.SubprocessError) as exc:  # pragma: no cover
        return {"readable": False, "probeError": type(exc).__name__}
    if raw.returncode != 0:
        return {"readable": False, "probeError": (raw.stderr or "").strip()[:200] or "ffprobe_erreur"}
    try:
        payload = json.loads(raw.stdout or "{}")
    except json.JSONDecodeError:
        return {"readable": False, "probeError": "json_invalide"}
    streams = payload.get("streams") or []
    if not streams:
        return {"readable": False, "probeError": "aucun_flux_video"}
    stream = streams[0]
    width = stream.get("width")
    height = stream.get("height")
    duration = stream.get("duration")
    fps = None
    rate = stream.get("r_frame_rate")
    if rate and "/" in rate:
        num, _, den = rate.partition("/")
        try:
            fps = round(float(num) / float(den), 2) if float(den) else None
        except ValueError:
            fps = None
    return {
        "readable": True,
        "probeError": None,
        "width": width,
        "height": height,
        "codec": stream.get("codec_name"),
        "durationSec": round(float(duration), 3) if duration else None,
        "fps": fps,
        "frames": int(stream["nb_frames"]) if str(stream.get("nb_frames", "")).isdigit() else None,
        "orientation": _orientation(width, height),
    }


def build_inventory(source_dir: Path = SOURCE_DIR) -> dict:
    if not source_dir.is_dir():
        raise FileNotFoundError(f"Dossier média introuvable : {source_dir}")

    items: list[dict] = []
    for path in sorted(source_dir.iterdir()):
        if not path.is_file():
            continue
        ext = path.suffix.lower()
        if ext not in MEDIA_EXTS:
            continue
        meta = {
            "path": str(path.relative_to(REPO_ROOT)),
            "name": path.name,
            "ext": ext.lstrip("."),
            "kind": _kind(ext),
            "bytes": path.stat().st_size,
        }
        meta.update(_probe(path))
        meta["sha256"] = _sha256(path)
        items.append(meta)

    # Doublons exacts (même SHA-256) : conserve le premier, marque les suivants.
    by_hash: dict[str, list[str]] = {}
    for item in items:
        by_hash.setdefault(item["sha256"], []).append(item["name"])
    for item in items:
        group = by_hash[item["sha256"]]
        item["duplicateOf"] = None if group[0] == item["name"] else group[0]

    duplicates = [
        {"sha256": digest, "files": names, "count": len(names)}
        for digest, names in sorted(by_hash.items(), key=lambda kv: -len(kv[1]))
        if len(names) > 1
    ]

    totals = {
        "files": len(items),
        "videos": sum(1 for i in items if i["kind"] == "video"),
        "images": sum(1 for i in items if i["kind"] == "image"),
        "gifs": sum(1 for i in items if i["kind"] == "gif"),
        "unreadable": sum(1 for i in items if i.get("readable") is False),
        "duplicateFiles": sum(len(d["files"]) - 1 for d in duplicates),
        "totalBytes": sum(i["bytes"] for i in items),
    }
    return {
        "generatedAt": datetime.now(timezone.utc).isoformat(),
        "sourceDir": str(source_dir.relative_to(REPO_ROOT)),
        "totals": totals,
        "duplicates": duplicates,
        "items": items,
    }


def _human_bytes(value: int) -> str:
    size = float(value)
    for unit in ("o", "Ko", "Mo", "Go"):
        if size < 1024 or unit == "Go":
            return f"{size:.1f} {unit}"
        size /= 1024
    return f"{value} o"


def render_markdown(inv: dict) -> str:
    t = inv["totals"]
    lines = [
        "# Inventaire des médias — `fitness_gym_works`",
        "",
        f"> Généré automatiquement par `scripts/media_inventory.py` le {inv['generatedAt']}.",
        "> Inventaire **en lecture seule** : aucun fichier original modifié.",
        "",
        "## Synthèse",
        "",
        "| Indicateur | Valeur |",
        "| --- | --- |",
        f"| Fichiers médias | {t['files']} |",
        f"| Vidéos (MP4) | {t['videos']} |",
        f"| Images (JPG/PNG) | {t['images']} |",
        f"| GIF | {t['gifs']} |",
        f"| Fichiers illisibles/corrompus | {t['unreadable']} |",
        f"| Doublons exacts (fichiers en trop) | {t['duplicateFiles']} |",
        f"| Poids total | {_human_bytes(t['totalBytes'])} |",
        "",
        "## Doublons exacts (SHA-256 identique)",
        "",
    ]
    if inv["duplicates"]:
        lines += ["| Empreinte (12) | Occurrences | Fichiers |", "| --- | --- | --- |"]
        for dup in inv["duplicates"]:
            files = ", ".join(f"`{n}`" for n in dup["files"])
            lines.append(f"| `{dup['sha256'][:12]}` | {dup['count']} | {files} |")
    else:
        lines.append("Aucun doublon exact détecté.")
    lines += [
        "",
        "## Vidéos",
        "",
        "| Fichier | Durée (s) | Résolution | Codec | Im/s | Orientation | Poids | Doublon de |",
        "| --- | --- | --- | --- | --- | --- | --- | --- |",
    ]
    for item in inv["items"]:
        if item["kind"] != "video":
            continue
        res = (
            f"{item.get('width')}×{item.get('height')}"
            if item.get("width")
            else "—"
        )
        dur = item.get("durationSec")
        lines.append(
            "| `{name}` | {dur} | {res} | {codec} | {fps} | {ori} | {size} | {dup} |".format(
                name=item["name"],
                dur=f"{dur:.1f}" if isinstance(dur, (int, float)) else "—",
                res=res,
                codec=item.get("codec") or "—",
                fps=item.get("fps") or "—",
                ori=item.get("orientation") or "—",
                size=_human_bytes(item["bytes"]),
                dup=item.get("duplicateOf") or "—",
            )
        )
    lines += [
        "",
        "## Images et GIF",
        "",
        "| Fichier | Type | Résolution | Poids | Doublon de |",
        "| --- | --- | --- | --- | --- |",
    ]
    for item in inv["items"]:
        if item["kind"] == "video":
            continue
        res = (
            f"{item.get('width')}×{item.get('height')}"
            if item.get("width")
            else "—"
        )
        lines.append(
            f"| `{item['name']}` | {item['kind']} | {res} | "
            f"{_human_bytes(item['bytes'])} | {item.get('duplicateOf') or '—'} |"
        )
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    inventory = build_inventory()
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    json_path = OUT_DIR / "fitness_gym_works_inventory.json"
    md_path = OUT_DIR / "fitness_gym_works_inventory.md"
    json_path.write_text(
        json.dumps(inventory, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    md_path.write_text(render_markdown(inventory), encoding="utf-8")
    t = inventory["totals"]
    print(
        f"Inventaire : {t['files']} fichiers "
        f"({t['videos']} vidéos, {t['images']} images, {t['gifs']} GIF), "
        f"{t['duplicateFiles']} doublon(s), {t['unreadable']} illisible(s)."
    )
    print(f"-> {json_path.relative_to(REPO_ROOT)}")
    print(f"-> {md_path.relative_to(REPO_ROOT)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
