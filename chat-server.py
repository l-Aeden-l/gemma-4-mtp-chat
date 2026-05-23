#!/usr/bin/env python3
"""
Chat Gemma 4 E2B - API Python LiteRT native v0.12.0
GPU via WebGPU / Direct3D 12 - Mode Persistant VRAM - MTP
Compatible Windows 10/11 - Python 3.11+
"""

import os
import sys
import tempfile
from pathlib import Path

# ── Suppression des logs LiteRT C++ ──────────────────────────────
# Ces variables doivent être définies AVANT tout import de litert_lm
# pour que le runtime C++ les lise à l'initialisation.
_log_dir = tempfile.mkdtemp()
os.environ["GLOG_log_dir"]       = _log_dir   # redirige les logs vers un dossier temp
os.environ["GLOG_logtostderr"]   = "0"         # ne plus écrire sur stderr
os.environ["GLOG_minloglevel"]   = "3"         # erreurs fatales uniquement
os.environ["TF_CPP_MIN_LOG_LEVEL"] = "3"

# Mode verbeux — décommenter pour diagnostiquer un problème :
# os.environ["GLOG_logtostderr"]   = "1"
# os.environ["GLOG_minloglevel"]   = "0"
# os.environ["TF_CPP_MIN_LOG_LEVEL"] = "0"

# ── Chemin du modèle — résolu dynamiquement ──────────────────────
# litert-lm stocke toujours les modèles dans %USERPROFILE%\.litert-lm\models\
# Path.home() résout le bon dossier pour n'importe quel utilisateur Windows
MODEL_NAME = "gemma-4-E2B-it.litertlm"
MODEL_PATH = Path.home() / ".litert-lm" / "models" / MODEL_NAME / "model.litertlm"

if not MODEL_PATH.exists():
    print(f" [ERREUR] Modele introuvable : {MODEL_PATH}")
    print(" Relance le .bat pour le telecharger.")
    sys.exit(1)

SYSTEM_PROMPT = "Répondez brièvement et directement, sans tableau ni formatage élaboré."
COMMANDES_QUITTER = {"/exit", "/quit", "/bye", "quit", "exit", "bye"}

# ── Import ───────────────────────────────────────────────────────
try:
    from litert_lm import Engine, Backend
except ImportError:
    print(" [ERREUR] litert-lm introuvable dans le venv.")
    print(" Relance le .bat pour l'installer.")
    sys.exit(1)

# ── Header ───────────────────────────────────────────────────────
print()
print(" ================================================================")
print("  GEMMA 4 E2B  |  Multi-Token Prediction  |  GPU LiteRT")
print(" ================================================================")
print()
print(f" Modele    : {MODEL_PATH}")
print(" Backend   : GPU (WebGPU / Direct3D 12)")
print(" Chargement en VRAM...")
print(" Premiere fois : compilation des shaders (~30 sec)")
print()

# ── Chargement moteur ────────────────────────────────────────────
try:
    engine = Engine(model_path=str(MODEL_PATH), backend=Backend.GPU())
    backend_actif = "GPU"
except Exception as e:
    print(" [GPU echoue] Tentative en CPU (performances reduites)...")
    try:
        engine = Engine(model_path=str(MODEL_PATH), backend=Backend.CPU())
        backend_actif = "CPU"
    except Exception as e2:
        print(f" [ERREUR FATALE] Impossible de charger le modele : {e2}")
        sys.exit(1)

# ── Conversation avec prompt système ─────────────────────────────
conversation = engine.create_conversation()

# Injection silencieuse du prompt système
try:
    for _ in conversation.send_message_async(
        f"[Instruction système] {SYSTEM_PROMPT} Réponds juste 'OK' pour confirmer."
    ):
        pass
except Exception:
    pass

print(f" [OK] Modele pret | Backend : {backend_actif}")
print(" Commandes : exit  quit  /bye  /exit  /quit  ou  Ctrl+C")
print(" ================================================================")
print()

# ── Boucle chat ──────────────────────────────────────────────────
while True:
    try:
        user = input(" >>> ").strip()

        if not user:
            continue

        if user.lower() in COMMANDES_QUITTER:
            print()
            print(" Au revoir !")
            break

        print()

        for chunk in conversation.send_message_async(user):
            if isinstance(chunk, dict):
                for part in chunk.get("content", []):
                    text = part.get("text", "")
                    if text:
                        print(text, end="", flush=True)
            else:
                if chunk:
                    print(chunk, end="", flush=True)

        print("\n")

    except (KeyboardInterrupt, EOFError):
        print()
        print(" Au revoir !")
        break

# ── Nettoyage du dossier log temporaire ──────────────────────────
try:
    import shutil
    shutil.rmtree(_log_dir, ignore_errors=True)
except Exception:
    pass