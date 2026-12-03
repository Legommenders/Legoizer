# Legoizer — Studio (Frontend and Backend)

This repository contains the visual frontend, FastAPI backend, execution scheduler and Studio tools. The sibling `../Legommenders` repository provides the algorithm implementations, preserving training, evaluation, resource preparation and export functionality.

```text
projects2/
├── Legoizer/                 # This project: studio/frontend + studio/backend
│   ├── .venv/                # Shared Python environment for Studio services
│   └── studio/backend/workspace/  # Generated configs, graphs, job logs and resource caches
└── Legommenders/             # Algorithm engine, including existing algorithm patches
    ├── model/ loader/ processor/ embedder/ utils/
    ├── config/
    ├── data/ checkpoints/
    └── trainer.py tester.py
```

## Set up both repositories

For a fresh installation, place compatible versions of both repositories under the same parent directory. The following commands apply once the split repositories have been published:

```bash
git clone --branch main https://github.com/Legommenders/Legoizer.git Legoizer
git clone --branch master https://github.com/Legommenders/Legommenders.git Legommenders
cd Legoizer
```

This repository does not contain algorithm implementations; running the backend requires the sibling algorithm repository. Building the Pages frontend from committed static snapshots does not require starting the algorithm engine.

## Use the existing environment

```bash
cd /data/zhanghn/projects2/Legoizer
bash studio/run.sh
# Default: http://127.0.0.1:8000/; stop with Ctrl+C or bash studio/stop.sh
```

Use another port with `BACKEND_PORT=8010 bash studio/run.sh`. For frontend development, use `STUDIO_DEV=1 bash studio/run.sh`.

The default engine location is resolved relative to this project, independently of the directory from which it is launched. To use another engine location:

```bash
LEGOMMENDERS_ROOT=/absolute/path/to/Legommenders bash studio/run.sh
```

## Reinstall or build

Legoizer maintains the complete constraints in `constraints-python311.txt`. The installer reads these constraints and the sibling engine requirements.txt; the algorithm repository does not need its own constraints file.

Python 3.11 and Node.js 20+ are required. Installation also requires the engine algorithm dependencies.

```bash
bash studio/setup.sh --python /path/to/python3.11 --torch cpu --dev
# For a GPU environment, use --torch cu128
cd studio/frontend
npm run build
```

The installation command included in training exports downloads the launcher from the `main` branch of `Legommenders/Legoizer`, then clones or fast-forwards both repositories:

- `https://github.com/Legommenders/Legoizer.git` → the specified Studio directory.
- `https://github.com/Legommenders/Legommenders.git` → the sibling `Legommenders` directory.

Remote one-command installation becomes available once both split repositories are published. Studio defaults to `main` and the engine to `master`. Use `LEGOMMENDERS_REF` to select an engine branch, or the launcher `--engine` option or `LEGOMMENDERS_ROOT` environment variable to select its location. Existing installations can train directly, skipping installation and updates. Updates refuse to overwrite local changes, branch conflicts or active tasks.

## Path conventions

- `APP_ROOT` refers to Legoizer; `ENGINE_ROOT` refers to Legommenders. The backend compatibility constant `REPO_ROOT` points to the engine.
- Algorithm imports, original YAML files, data and weights come from the engine. Studio switches its working directory to the engine during initialization so existing relative paths resolve correctly.
- Studio-generated configurations, run records, graphs and caches stay in this project workspace. Engine paths may remain relative; Studio artifacts outside the engine use absolute paths.
- All training and preparation subprocesses inherit both directories in `PYTHONPATH` and run from the engine directory. Studio is not linked back into the algorithm directory.
- Each Legoizer instance has its own workspace; engine resources and weights are managed by the configured Legommenders directory.

## Validation

```bash
source studio/scripts/env.sh
"$STUDIO_PYTHON" -m pytest "$REPO_ROOT/studio/backend/tests" -q
(cd studio/frontend && npm test && npm run build)
bash studio/doctor.sh
```

See the [Studio guide](studio/README.md) for detailed interface documentation. Run installation and startup commands from Legoizer, and algorithm CLI commands from Legommenders.

See the [integration record](docs/UPSTREAM_INTEGRATION.md) for upstream v2.2 integration, version reconciliation and real training results.

Algorithm engine and upstream attribution: [Legommenders](https://github.com/Legommenders/Legommenders). See [LICENSE](LICENSE) for the retained copyright and license notice.
