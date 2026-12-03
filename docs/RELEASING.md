# Preparing a GitHub release

This guide covers the standalone Legoizer application. The algorithm engine is
published separately as [Legommenders](https://github.com/Legommenders/Legommenders).
Commands run from the Legoizer root unless stated otherwise.

## Source and attribution

Preserve `LICENSE` and the upstream attribution in the root README. A new Studio
repository can start from the reviewed current source; the old combined Git history
is not a runtime requirement. Do not copy the engine's implementation or Git
metadata into Legoizer.

The default repository and branch pairs are:

| Application | Repository | Branch |
| --- | --- | --- |
| Studio frontend/backend | `Legommenders/Legoizer` | `main` |
| Algorithm engine | `Legommenders/Legommenders` | `master` |

Initialize or configure each repository independently before running Git release
commands. Review the staged files before committing. Publication and any replacement
of existing remote history are separate steps; these scripts do not publish code.

## Checks

1. Prepare compatible sibling Legoizer and Legommenders checkouts. Install from
   the Legoizer root with a fresh Python 3.11 environment. Keep the optional
   `../Legommenders/.data` absent when checking automatic acquisition.
2. Run doctor, backend tests, frontend tests, and both frontend builds as applicable.
   Follow [development instructions](DEVELOPMENT.md) and [mode instructions](STUDIO_MODES.md).
3. Open the built application, load a template, validate/compile/export a model,
   and save/reload a graph. The loader must resolve the sibling engine's classes
   and YAML while generated files stay in Studio's workspace.
4. Run a small real training/evaluation workflow. Check preparation, logs, metrics,
   cancellation, reusable caches, and the exported package's CLI/result workflow.
   Validate optional raw-data overrides in the engine's `.data` independently.
5. In an initialized Git repository, review `git status --short` and
   `git diff --check`. Environments, dependencies, build outputs, workspace,
   runtime logs, and real credentials must stay outside the source release.
   Ignore rules do not remove files that are already tracked.
6. Review the staged source for credentials, private URLs, unintended machine paths,
   and large runtime files. Dataset/model assets and checkpoints belong to engine
   resources or ignored runtime directories, not to the Studio source archive.
7. Publish compatible Studio `main` and engine `master` versions before relying
   on the generated remote installer. It fetches both repositories and only
   fast-forwards existing checkouts; it does not resolve local changes or divergence.
8. Review GitHub Actions after publication. Local checks and GitHub CI runs are
   separate validation records.

After creating a reviewed commit, `git archive` can produce a source archive.
Do not archive an entire working directory after installation or training;
ignored environments and resources can be many GB.

## Suggested Studio source release contents

- `studio/frontend/` and `studio/backend/`, including their tests and typed schemas.
- `studio/scripts/`, setup/run/doctor/stop wrappers, and `.github/workflows/`.
- Root dependency entry points, `constraints-python311.txt`, and frontend lockfile.
- README, data/development/mode/release guides, validation records, and `LICENSE`.
- Public component/template and Benchmark snapshots required by the Pages build.

The engine's `model/`, `loader/`, `processor/`, `embedder/`, `config/`, `.model`,
`.data.example`, `trainer.py`, and `tester.py` remain in the Legommenders repository.
