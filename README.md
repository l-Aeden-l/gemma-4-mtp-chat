# Gemma 4 E2B — Chat local MTP sur petit PC

Chat en ligne de commande utilisant **Gemma 4 E2B** de Google,
tournant entièrement **en local** via LiteRT.
Aucune connexion à une API externe n'est requise après le premier lancement.

Ce projet vise à rendre accessible le processus **MTP (Multi-Token Prediction)**
de Gemma 4 sur des configurations modestes — du vieux PC avec GTX 1000
jusqu'aux machines récentes avec GPU moderne ou NPU.

---

## Démarrage rapide

Double-cliquez sur `gemma-chat.bat`.

Le script s'occupe de tout :
- Vérification et installation automatique de Python 3.11 si nécessaire
- Installation de `litert-lm`
- Téléchargement du modèle (~2.4 Go, une seule fois)
- Création d'un environnement virtuel Python isolé
- Lancement du chat

---

## Prérequis matériels et logiciels

| Composant | Minimum | Recommandé |
|-----------|---------|------------|
| OS | Windows 10 64-bit | Windows 11 |
| Python | 3.11 | 3.11 ou 3.12 |
| GPU | Compatible DirectX 12 | NVIDIA GTX 1000+ / AMD RX 5000+ |
| VRAM | 4 Go | 8 Go |
| RAM (CPU fallback) | 8 Go | 16 Go |
| Disque | 3 Go libres | SSD recommandé |
| Internet | Requis au 1er lancement | — |

---

## Pourquoi Python 3.11 minimum ?

La dépendance `tomllib` utilisée par `litert-lm` est **intégrée nativement
dans Python à partir de la version 3.11** (PEP 680).

Les versions antérieures (3.9, 3.10) produisent cette erreur fatale :
```
ModuleNotFoundError: No module named 'tomllib'
```

Le `.bat` détecte automatiquement si Python 3.11+ est présent.
Si ce n'est pas le cas, il télécharge et installe **Python 3.11.9**
depuis le site officiel (`python.org`) et l'ajoute au **PATH utilisateur**
(sans nécessiter de droits administrateur).

---

## Compatibilité GPU

| GPU | Support |
|-----|---------|
| NVIDIA GTX 1000+ (Pascal et +) | ✅ GPU via WebGPU / Direct3D 12 |
| NVIDIA RTX (toutes générations) | ✅ GPU via WebGPU / Direct3D 12 |
| AMD RX 5000+ (RDNA et +) | ✅ GPU via WebGPU / Direct3D 12 |
| Intel Arc | ✅ GPU via WebGPU / Direct3D 12 |
| GPU ancien sans DirectX 12 | ⚠️ Fallback CPU automatique |
| CPU seul (pas de GPU) | ✅ Fonctionnel mais lent |

> LiteRT utilise **WebGPU via Direct3D 12** sur Windows.
> DirectX 12 est disponible sur Windows 10/11 avec les drivers GPU à jour.

---

## MTP — Multi-Token Prediction

Le modèle Gemma 4 E2B intègre un **drafter MTP** qui prédit plusieurs
tokens à la fois au lieu d'un seul, accélérant significativement
la génération sur GPU. LiteRT l'active automatiquement quand le
backend GPU est disponible.

---

## Structure du projet

```
GEMMA 4 MTP/
├── gemma-chat.bat      # Lanceur principal (setup + démarrage)
├── chat-server.py      # Script de chat (API Python LiteRT)
├── README.md           # Ce fichier
└── venv/               # Environnement virtuel Python (créé automatiquement)
```

Le modèle est stocké dans :
```
%USERPROFILE%\.litert-lm\models\gemma-4-E2B-it.litertlm\
```

---

## Utilisation

```
 >>> Bonjour, comment vas-tu ?
 >>> Explique-moi le MTP en deux phrases
 >>> exit
```

Commandes de sortie : `exit` `quit` `/bye` `/exit` `/quit` ou `Ctrl+C`

---

## Configuration avancée

**Modifier le prompt système** dans `chat-server.py` :
```python
SYSTEM_PROMPT = "Répondez brièvement et directement, sans tableau ni formatage élaboré."
```

**Activer les logs détaillés LiteRT** (pour diagnostiquer un problème) :
```python
# Décommenter dans chat-server.py :
# os.environ["GLOG_minloglevel"] = "0"
# os.environ["TF_CPP_MIN_LOG_LEVEL"] = "0"
```

---

## Sources

- [LiteRT-LM — Google AI Edge](https://github.com/google-ai-edge/LiteRT-LM)
- [Gemma 4 E2B sur Hugging Face](https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm)
- [Documentation LiteRT-LM CLI](https://ai.google.dev/edge/litert-lm/cli)