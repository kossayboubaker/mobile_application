"""Vérifie l'intégrité d'une sauvegarde MongoDB produite par server/src/backup.js.

Usage : python scripts/verify_backup.py backups/<dossier>
Contrôle : taille, SHA-256 et nombre de documents de chaque fichier vs manifest.json.
"""

import hashlib
import json
import sys
from pathlib import Path


def verify(backup_dir: Path) -> int:
    manifest_path = backup_dir / "manifest.json"
    if not manifest_path.exists():
        print(f"ERREUR: manifest introuvable dans {backup_dir}")
        return 1
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    failures = []
    total_docs = 0
    for entry in manifest.get("files", []):
        file_path = backup_dir / entry["file"]
        if not file_path.exists():
            failures.append(f"{entry['file']}: fichier manquant")
            continue
        raw = file_path.read_bytes()
        digest = hashlib.sha256(raw).hexdigest()
        if len(raw) != entry["bytes"]:
            failures.append(f"{entry['file']}: taille {len(raw)} != {entry['bytes']}")
        if digest != entry["sha256"]:
            failures.append(f"{entry['file']}: sha256 {digest[:12]} != {entry['sha256'][:12]}")
        try:
            docs = json.loads(raw.decode("utf-8"))
        except Exception as error:  # noqa: BLE001
            failures.append(f"{entry['file']}: JSON invalide ({error})")
            continue
        if not isinstance(docs, list) or len(docs) != entry["count"]:
            failures.append(f"{entry['file']}: {len(docs) if isinstance(docs, list) else '?'} docs != {entry['count']}")
        total_docs += len(docs) if isinstance(docs, list) else 0
    if len(manifest.get("files", [])) != manifest.get("collectionCount"):
        failures.append("collectionCount incohérent avec la liste des fichiers")
    if total_docs != manifest.get("totalDocuments"):
        failures.append(f"totalDocuments {total_docs} != {manifest.get('totalDocuments')}")
    if failures:
        print("BACKUP INVALIDE")
        for failure in failures:
            print(f"  - {failure}")
        return 1
    print(
        f"BACKUP OK - {manifest['collectionCount']} collections, {total_docs} documents, "
        f"tailles et SHA-256 conformes ({manifest['createdAt']})"
    )
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Usage: python scripts/verify_backup.py backups/<dossier>")
        sys.exit(2)
    sys.exit(verify(Path(sys.argv[1])))
