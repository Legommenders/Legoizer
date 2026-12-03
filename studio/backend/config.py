"""Studio-wide paths and runtime constants.

The studio is deliberately kept *outside* the Legommenders core packages so
that nothing in ``model/``, ``loader/`` or ``trainer.py`` has to be touched.
"""
from __future__ import annotations

import os
import sys
from pathlib import Path

BACKEND_ROOT: Path = Path(__file__).resolve().parent
STUDIO_ROOT: Path = BACKEND_ROOT.parent
APP_ROOT: Path = STUDIO_ROOT.parent
INVOCATION_ROOT: Path = Path.cwd()
ENGINE_ROOT: Path = Path(os.environ.get("LEGOMMENDERS_ROOT", APP_ROOT.parent / "Legommenders")).expanduser().resolve()
if not (ENGINE_ROOT / "trainer.py").is_file() or not (ENGINE_ROOT / "model/lego_config.py").is_file():
    raise RuntimeError(f"Legommenders engine not found at {ENGINE_ROOT}. Set LEGOMMENDERS_ROOT to its directory.")
# Compatibility name: backend data/config paths belong to the engine.
REPO_ROOT: Path = ENGINE_ROOT
for _root in (APP_ROOT, ENGINE_ROOT):
    if str(_root) not in sys.path:
        sys.path.insert(0, str(_root))
os.environ["LEGOMMENDERS_ROOT"] = str(ENGINE_ROOT)
os.environ["PYTHONPATH"] = os.pathsep.join(dict.fromkeys([
    str(APP_ROOT), str(ENGINE_ROOT), *filter(None, os.environ.get("PYTHONPATH", "").split(os.pathsep))
]))
# RefConfig, UniTok and original model loaders resolve engine-relative paths.
# All Studio entry points use this same process working directory.
os.chdir(ENGINE_ROOT)

WORKSPACE: Path = BACKEND_ROOT / "workspace"
RUNS_DIR: Path = WORKSPACE / "runs"
GENERATED_DIR: Path = WORKSPACE / "generated"
GRAPHS_DIR: Path = WORKSPACE / "graphs"

CONFIG_DIR: Path = REPO_ROOT / "config"
MODEL_CONFIG_DIR: Path = CONFIG_DIR / "model"
DATA_CONFIG_DIR: Path = CONFIG_DIR / "data"
RECBENCH_CONFIG_DIR: Path = CONFIG_DIR / "recbench"
EMBED_CONFIG_DIR: Path = CONFIG_DIR / "embed"
EXP_CONFIG_DIR: Path = CONFIG_DIR / "exp"

for _directory in (WORKSPACE, RUNS_DIR, GENERATED_DIR, GRAPHS_DIR):
    _directory.mkdir(parents=True, exist_ok=True)

# Client-supplied paths are never used verbatim: they are always resolved
# against these server-controlled allow-lists.
TRAINER_SCRIPT: Path = REPO_ROOT / "trainer.py"
TESTER_SCRIPT: Path = REPO_ROOT / "tester.py"
DEFAULT_EXP_CONFIG: Path = EXP_CONFIG_DIR / "default.yaml"
DEFAULT_EMBED_CONFIG: Path = EMBED_CONFIG_DIR / "null.yaml"

TASKS = ("matching", "ranking")
GRAPH_SCHEMA_VERSION = "1.0"


def runtime_path(path: Path) -> Path:
    """Engine files retain relative paths; Studio artifacts use absolute paths."""
    path = path.resolve()
    return path.relative_to(ENGINE_ROOT) if path.is_relative_to(ENGINE_ROOT) else path


def allowed_runtime_path(path: Path) -> bool:
    """Permit only engine files and this Studio's owned workspace."""
    path = path.resolve()
    return path.is_relative_to(REPO_ROOT.resolve()) or path.is_relative_to(WORKSPACE.resolve())
