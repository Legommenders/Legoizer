"""Exercise the sibling-engine boundary without source-tree aliases."""
import json
from pathlib import Path
import subprocess
import sys

import pytest
from studio.backend.config import APP_ROOT, ENGINE_ROOT, WORKSPACE, GENERATED_DIR, runtime_path
from studio.backend.executor.provision import resource_env, within_repo


def test_child_process_resolves_both_repositories():
    result = subprocess.run([sys.executable, '-c',
        'import json, studio.backend.config as c, trainer, model.lego_config as m; '
        'print(json.dumps([str(c.APP_ROOT), str(c.ENGINE_ROOT), trainer.__file__, m.__file__]))'],
        cwd=ENGINE_ROOT, env=resource_env(), text=True, capture_output=True, check=True)
    paths = json.loads(result.stdout.strip().splitlines()[-1])
    assert paths[:2] == [str(APP_ROOT), str(ENGINE_ROOT)]
    assert Path(paths[2]).parent == ENGINE_ROOT
    assert Path(paths[3]).is_relative_to(ENGINE_ROOT / 'model')
    assert not (APP_ROOT / 'trainer.py').exists()
    assert not (ENGINE_ROOT / 'studio').exists()


def test_workspace_paths_and_resource_boundary():
    assert runtime_path(ENGINE_ROOT / 'config/model/naml.yaml') == Path('config/model/naml.yaml')
    assert runtime_path(GENERATED_DIR / 'test.yaml') == GENERATED_DIR / 'test.yaml'
    assert within_repo(WORKSPACE / 'resources') == WORKSPACE / 'resources'
    with pytest.raises(ValueError):
        within_repo(APP_ROOT / 'README.md')
    with pytest.raises(ValueError):
        within_repo(ENGINE_ROOT.parent / 'outside')


def test_compilation_uses_studio_artifacts_and_real_engine(naml_graph):
    from studio.backend.compiler.compiler import compile_graph
    from studio.backend.schemas.graph import GraphJson
    result = compile_graph(GraphJson.model_validate(naml_graph))
    assert Path(result.generated_file).is_relative_to(GENERATED_DIR)
    assert Path(result.exp_config).is_relative_to(GENERATED_DIR)
    assert result.compatible_with_reference


def test_missing_engine_fails_with_actionable_error(tmp_path):
    import os
    result = subprocess.run([sys.executable, '-c', 'import studio.backend.config'],
        cwd=APP_ROOT, env=dict(os.environ, LEGOMMENDERS_ROOT=str(tmp_path)),
        capture_output=True, text=True)
    assert result.returncode != 0
    assert 'Set LEGOMMENDERS_ROOT' in result.stderr
