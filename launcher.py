"""
Wrapper qui supprime les logs LiteRT C++ au niveau du handle Windows natif,
puis lance chat-server.py avec stdin/stdout pleinement interactifs.
"""
import os
import sys
import msvcrt
import ctypes

# ── Redirection du handle STDERR Windows natif vers nul ──────────
# C'est le seul moyen d'intercepter les logs du runtime C++ LiteRT
# qui écrit directement sur le handle Win32, hors portée de Python.
try:
    nul = open(os.devnull, 'w')
    nul_handle = msvcrt.get_osfhandle(nul.fileno())
    kernel32 = ctypes.windll.kernel32
    STD_ERROR_HANDLE = -12
    kernel32.SetStdHandle(STD_ERROR_HANDLE, nul_handle)
except Exception:
    pass  # si ça échoue, on continue quand même sans planter

# ── Lancement du chat ────────────────────────────────────────────
exec(open(os.path.join(os.path.dirname(__file__), "chat-server.py"), encoding="utf-8").read())