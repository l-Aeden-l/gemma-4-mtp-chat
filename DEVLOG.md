# DEVLOG — Gemma 4 E2B Chat local via LiteRT

Journal de développement retraçant les problèmes rencontrés
et les solutions trouvées, du premier lancement jusqu'au
système fonctionnel.

---

## Étape 1 — Mauvaise commande litert-lm

**Problème** : Le `.bat` utilisait `litert-lm server` qui n'existe pas.
Le serveur ne se lançait jamais, d'où le chargement infini du
script Python qui attendait une connexion HTTP.

**Diagnostic** : `litert-lm -h` → la commande s'appelle `serve`, pas `server`.

**Solution** : Remplacer `server` par `serve`.

---

## Étape 2 — Mauvais arguments de litert-lm serve

**Problème** : `litert-lm serve` ne supporte pas `--from-huggingface-repo`,
`--backend`, ni `--enable-speculative-decoding`. Ces arguments
n'existent que dans la commande `import`.

**Diagnostic** : `litert-lm serve -h` → seuls `--host`, `--port`,
`--api` et `--verbose` sont supportés.

**Solution** : Séparer l'import du modèle (`litert-lm import`) du
lancement du serveur (`litert-lm serve`).

---

## Étape 3 — Le serveur serve ne charge aucun modèle

**Problème** : `litert-lm serve` démarrait mais répondait 404 sur
tous les endpoints testés. Le `--verbose` n'affichait rien après
le message de démarrage.

**Diagnostic** : Le serveur `serve` est marqué **alpha** en v0.11.0.
Il ouvre un socket mais ne charge aucun modèle et n'expose aucun
endpoint documenté. Toutes les tentatives curl (OpenAI, Gemini,
`/generate`, `/v1/models`) retournaient 404.

**Solution** : Abandonner complètement `litert-lm serve` et passer
à l'**API Python native** de litert-lm, sans serveur HTTP.

---

## Étape 4 — Python 3.10 incompatible avec litert-lm

**Problème** : `litert-lm` dans le venv plantait immédiatement avec :
```
ModuleNotFoundError: No module named 'tomllib'
```

**Diagnostic** : `tomllib` est intégré nativement dans Python
à partir de la version 3.11 (PEP 680). Python 3.10 ne le possède pas.

**Solution** : Détecter la version Python dans le `.bat` et installer
automatiquement Python 3.11.9 depuis python.org si nécessaire,
avec ajout au PATH utilisateur (sans droits admin).

---

## Étape 5 — Mauvais noms de classes API Python

**Problème** : Les classes `LlmInference`, `LlmInferenceOptions`
supposées dans le code ne correspondent pas à la v0.12.0.

**Diagnostic** : `python -c "import litert_lm; print(dir(litert_lm))"` →
les vraies classes sont `Engine`, `Backend`, `Session`, `Conversation`.

**Solution** : Utiliser `Engine(model_path=..., backend=Backend.GPU())`
et `engine.create_conversation()`.

---

## Étape 6 — Mauvais argument Engine

**Problème** : `Engine(model=MODEL_ID)` → `TypeError: missing argument 'model_path'`.

**Diagnostic** : L'argument s'appelle `model_path` et prend un chemin
absolu vers le fichier `.litertlm`, pas un identifiant de modèle.

**Solution** :
```python
MODEL_PATH = Path.home() / ".litert-lm" / "models" / "gemma-4-E2B-it.litertlm" / "model.litertlm"
engine = Engine(model_path=str(MODEL_PATH), backend=Backend.GPU())
```

---

## Étape 7 — Mauvaise classe pour le chat

**Problème** : `Session` n'a pas de méthode `send_message_async`.
`Conversation(engine)` → `TypeError: missing argument 'conv_ptr'`.

**Diagnostic** : `print(dir(engine))` → la bonne méthode est
`engine.create_conversation()`, pas `Conversation(engine)`.

**Solution** :
```python
conversation = engine.create_conversation()
for chunk in conversation.send_message_async(user):
    ...
```

---

## Étape 8 — Format brut des chunks de réponse

**Problème** : Les tokens s'affichaient sous forme de dictionnaires bruts :
```
{'role': 'assistant', 'content': [{'type': 'text', 'text': 'Bonjour'}]}
```

**Solution** : Extraire le texte manuellement :
```python
for chunk in conversation.send_message_async(user):
    if isinstance(chunk, dict):
        for part in chunk.get("content", []):
            print(part.get("text", ""), end="", flush=True)
```

---

## Étape 9 — Le venv utilisait le mauvais Python

**Problème** : Malgré `litert-lm` installé dans le venv, le script
plantait avec "litert-lm introuvable". Le `.bat` appelait `python`
(Python système) au lieu du Python du venv.

**Solution** : Appeler explicitement `venv\Scripts\python.exe`
au lieu de `python` dans le `.bat`.

---

## Étape 10 — Logs verbeux LiteRT illisibles

**Problème** : Au démarrage, des centaines de lignes `I0000`,
`INFO`, `WARNING` du runtime C++ de LiteRT envahissaient le terminal,
rendant l'interface inutilisable.

**Tentatives échouées** :
- `os.environ["GLOG_minloglevel"] = "3"` → ignoré par le C++
- `sys.stderr = open(log_file)` → Python stderr redirigé,
  mais le C++ écrit sur le handle Windows natif, hors portée
- `2>nul` dans le `.bat` → casse l'input interactif (`>>>` disparaît)
- `2>litert.log` → même problème
- `powershell -Command "... 2>$null"` → casse stdin et charge
  le profil PowerShell

**Solution finale** : Créer `launcher.py` qui redirige le handle
`STD_ERROR_HANDLE` Win32 natif avant tout import, via `ctypes` :
```python
import ctypes, msvcrt, os
nul = open(os.devnull, 'w')
nul_handle = msvcrt.get_osfhandle(nul.fileno())
ctypes.windll.kernel32.SetStdHandle(-12, nul_handle)
```
Le `.bat` lance `launcher.py` qui exécute `chat-server.py`
avec stdin/stdout pleinement interactifs et stderr C++ muselé.

---

## Étape 11 — Détection Windows fragile

**Problème** : Le parsing de `ver` dans le `.bat` pour détecter
la version Windows plantait silencieusement et fermait la fenêtre.

**Solution** : Remplacer par une requête PowerShell ciblée :
```bat
for /f "tokens=*" %%v in ('powershell -NoProfile -command
  "(Get-WmiObject Win32_OperatingSystem).Version"') do set WIN_BUILD=%%v
```

---

## Résultat final

| Composant | Solution retenue |
|-----------|-----------------|
| Inférence | API Python LiteRT native (pas de serveur HTTP) |
| Modèle | `litert-lm import` + `Engine` + `create_conversation()` |
| GPU | WebGPU via Direct3D 12 (GTX 1070 Pascal) |
| MTP | Activé automatiquement via `tf_lite_mtp_drafter` |
| Logs C++ | `SetStdHandle` Win32 via `ctypes` dans `launcher.py` |
| Python | Auto-installation 3.11.9 si version < 3.11 |
| Portabilité | `Path.home()` pour le chemin modèle, `%~dp0` pour le projet |