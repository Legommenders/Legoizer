# Studio: local editor and server modes

One frontend supports two explicit build modes. Server mode is the default;
backend failure does not silently switch modes or replace the component catalog.

Paths beginning with `studio/` are relative to Legoizer. The algorithm engine
lives in sibling `../Legommenders` or `LEGOMMENDERS_ROOT`; algorithm paths in
resolved configurations are interpreted from the engine root. Commands below run
from the Legoizer root unless stated otherwise.

## Server

Use the existing backend and `npm run build`. `VITE_STUDIO_API_URL` optionally
sets the API base (including `/api`); otherwise `/api` is used. Remote backends
need HTTPS, authentication appropriate for deployment, and the exact frontend
origin in `STUDIO_CORS_ORIGINS`. There is no runtime remote-backend connection UI.

## Local editor

Regenerating the catalog requires the configured sibling engine and Studio's
Python environment. Building already committed snapshots only requires Node/npm.
Run catalog export from the Legoizer root:

```bash
.venv/bin/python -m studio.scripts.export_catalog
cd studio/frontend
npm ci
STUDIO_BASE_PATH=/Legoizer/ npm run build:pages
```

Publish `studio/frontend/dist-pages` to GitHub Pages. For a root/custom domain use `/`
as the base path. The **Studio GitHub Pages** workflow builds and deploys the
committed catalog automatically on pushes to `main`, and also supports manual
runs. Configure Pages to use GitHub Actions. Local use requires no publication.

Regenerate and commit `public/catalog.json` after changing Python components,
configuration schemas, templates or model defaults. It contains only public
metadata/configuration, never local environment paths, tokens or training records.
Changes to algorithm components belong in Legommenders; commit the refreshed
public snapshot in Legoizer.
The recorded source revision identifies the catalog baseline. Local mode never
requests `/api`: it uses static catalog/templates, browser validation/compiler,
local project storage and file import/export. Training/evaluation/resource controls
explain that execution happens on the user's server. Benchmark uses a bundled static snapshot in local mode. Python instantiation
checks run in server mode.

## Portable packages

Open **YAML Preview**. Set a relative directory, generate
the package, then copy any file/commands or download individual files/a ZIP.
The same interface is available in server mode, where configs are resolved by Python.

For manual execution, extract the ZIP into the installed Legoizer directory,
activate its Python environment, and run the displayed commands from that root.
The sibling engine must also be installed. The generated commands export the
application/engine import paths, prepare the package with Studio, then invoke
`trainer.py` with the engine as the working directory. The ZIP includes
`config/exported/<name>/{model,exp,data,embed}.yaml`, `prepare.json`, `graph.json`
and bilingual README content selected by the UI language. Copy users must save
these files under the displayed directory. Run the displayed resource preparation
command before training. Preparation can download resources and replaces the
package's data/embed YAML with prepared configs. External HF preparation also
writes `prepared-model.yaml`, which its training command uses. No automatic
training or download occurs when exporting. Install the project dependencies and
provide the raw datasets/authorized HF_TOKEN as needed. Package files are relative
to the Legoizer root; framework data/model paths resolve from the engine root.
Set device and seed in Training before export. Both frontend modes offer Auto,
CPU, CUDA(Auto) and manual CUDA selection in the shared training settings.
Manual CUDA selection accepts a non-negative GPU index; server mode also checks
that index against the detected device count. With `CUDA_VISIBLE_DEVICES`, use
a visible device index. The server-run dialog inherits the current training
settings; it has no independent device selector. General Auto detects CPU/CUDA
on the execution machine and selects the visible GPU with the most free memory
when CUDA is available. Select CPU explicitly for CPU execution. The exported
package retains the seed.

Local YAML import accepts resolved model YAML; unresolved imports/variables are
rejected. Graph JSON preserves all training/dataset settings and is preferred for
moving projects between modes. Browser-known columns come from the static config;
additional columns present only in server UniTok tables require server mode or a
refreshed catalog. Static checks cannot verify files, GPU memory or Python construction.

## Separate build outputs

`npm run build` explicitly selects server mode, uses root asset URLs and writes
`dist/`, which the Python backend serves. `npm run build:pages` explicitly selects
local mode and writes `dist-pages/`. Pages builds never clean or overwrite `dist/`.
Use `STUDIO_BASE_PATH=/Legoizer/ npm run preview:pages` to preview a Pages build
with the same base path used when building. Mode selection overrides a leftover
`VITE_STUDIO_MODE` environment variable for these two build scripts.

## Static Benchmark

Local mode reads `public/benchmark.json` from the Pages base path, including all
configuration details. Filtering, sorting, charts and JSON downloads work without
backend calls. The display label is November 16 data; `snapshot_date` stores the
configured display date.
Server mode continues to use the live API. Rebuild Pages after updating the static snapshot. Refresh explicitly from the root:

```bash
.venv/bin/python -m studio.scripts.export_benchmark --display-date 2026-11-16
```

## One-command server execution

In YAML Preview choose **Export and run on your server**. Local-mode Train opens
the same dialog; server-mode Train still submits online runs. Set the project
and uploaded ZIP paths, package folder and installation profile. Paths may be
absolute or begin with `~/`; the defaults are `~/legoizer` and
`~/legoizer-export.zip`. The server shell expands `~/` to the home directory.
The export uses the current Training device and CUDA index. Change those settings
before exporting; the dialog does not maintain a separate device override.
Download the ZIP and upload it to the configured server path. The generated
installation command downloads the launcher from GitHub, saves it beside the ZIP
as `legoizer-launch.sh`, then executes it only when the download succeeds. No
separate script download, extraction or Python installation is needed. Copy the
generated commands:

```bash
curl --fail --location --retry 2 --output /tmp/legoizer-launch.sh https://raw.githubusercontent.com/Legommenders/Legoizer/main/studio/scripts/launch.sh && \
bash /tmp/legoizer-launch.sh install --project /srv/Legoizer --profile training --torch cpu
bash /tmp/legoizer-launch.sh train --project /srv/Legoizer --bundle /tmp/legoizer-export.zip
```

Installation follows Studio **main** and algorithm engine **master**, with no source revision
lock. The script is fetched from main and first installation clones Studio main and engine master. Rerun
the same installation command to fetch and fast-forward both existing checkouts.
The installer never resets local edits, switches branches or force-merges history:
commit/stash local work and resolve divergence yourself before retrying. Finish or
cancel active jobs before updates. Git checkouts are required for repeatable source
updates; archive installations must migrate to a new Git checkout. Dependency
fingerprints still allow matching environments to be reused. Full Studio rebuilds
when the source revision changes; restart an already running service afterwards.

`run` combines installation/update and training when passed `--bundle`. Auto detects
CPU/CUDA; CUDA must pass a real PyTorch check. Explicit CUDA never falls back to CPU.
GPU indices refer to devices visible through CUDA_VISIBLE_DEVICES.

### Profiles and prerequisites

* **Use existing installation (train only)**: skip the installation step, source
  updates and launcher download. Upload a fresh ZIP and use the existing project's
  `.venv/bin/python` task runner directly. Status/log/cancel/result commands use the
  same existing runner. No launcher file is required. Resource preparation still
  happens as needed during training.

* **training** (default): Python and the common training/resource executor; no
  Node.js, frontend build or web service. Shared Python API/schema packages remain
  dependencies of the common executor.
* **studio**: training plus Node/npm and a frontend build. Start the installed app
  with `bash studio/run.sh`; installation does not start it.

Linux/WSL2, Bash, curl, tar and Git are required. The launcher uses Python 3.11 if
available, otherwise installs uv and managed Python inside the project's `.tools/`,
without sudo or shell profile changes. The uv installer comes from its official
HTTPS endpoint. Full Studio downloads Node.js 22 when absent and verifies its
published SHA-256, then builds from current main. Prebuilt frontend releases are
not yet published. Existing Node must be 20+. GPU drivers and basic system tools
must already be installed. Allow access to GitHub, Python/PyTorch package sources
and resource publishers. Environment fingerprints cover dependency inputs and
CPU/CUDA flavor; reuse still requires pip consistency and runtime checks.

For an existing checkout, the lower-level installer also supports:

```bash
bash studio/setup.sh --profile training --python /path/to/python3.11 --torch cpu
```

Its historical default remains `--profile studio`.

### Packages, jobs and results

Manifest format 1 records source revision, SHA-256 for six configuration files and
dependency inputs, plus device/seed metadata. Imports reject unsafe ZIP paths,
duplicates, oversized contents, and checksum failures.
Source and dependency metadata is informational and never blocks a newer runtime.
Graph/schema/config validation still applies; a future incompatible schema may
require re-exporting a package. Checksums detect corruption, not publisher authenticity. Old ZIPs must be exported
again for the launcher; existing manual trainer commands remain usable.

Each training command returns a new run ID, preserving the source ZIP under
`studio/backend/workspace/runs/<id>/source.zip`. Inputs are copied to a unique
generated directory before preparation modifies them. The CLI uses the same
executor, provisioner and real trainer as online Studio, with logs, metrics,
cancellation and run history. It runs detached from SSH. Repeating a command starts
a new experiment, **not checkpoint resume**. File device locks coordinate online
and CLI training; preparation can run concurrently with resource cache locks.

```bash
bash /tmp/legoizer-launch.sh status --project /srv/Legoizer RUN_ID
bash /tmp/legoizer-launch.sh logs --project /srv/Legoizer RUN_ID --follow
bash /tmp/legoizer-launch.sh cancel --project /srv/Legoizer RUN_ID
bash /tmp/legoizer-launch.sh result --project /srv/Legoizer RUN_ID --output /tmp/result.zip
```

Replace RUN_ID with the submitted ID. Finished tasks export a ZIP with the real run
record, effective configurations, log and available metric CSV. Model weights stay
at trainer checkpoint paths. Self-hosted Studio lists CLI runs from the same
checkout, including workers surviving backend restarts. Browser result import and
runtime remote-backend connections are future extensions. If a token is entered in
Training, the server-run ZIP includes a checksum-verified `credentials.json` and the
dialog warns that the ZIP contains a secret. The updated CLI uses it automatically,
otherwise falling back to the server's HF_TOKEN. It passes the token through the
worker environment, with log redaction, and excludes credentials from the retained
run package and result exports. Keep the original ZIP private. Target checkouts
must have this credential-aware package loader/CLI; older runtimes need updating.
The token must already be authorized to access the model.

### Release preparation

Publish Studio to `Legommenders/Legoizer` **main** and the compatible engine to
`Legommenders/Legommenders` **master**. Installation commands fetch the launcher
from Studio main and install/update the repositories as separate directories. Refresh the static catalog and rebuild
both frontend modes after component/schema/default changes, then publish the desired
artifacts. An older export may run on a newer source version without matching Git
SHAs or dependency fingerprints; its actual configs still need to be valid.

### CUDA automatic selection for exported jobs

Select **CUDA(Auto)** in Training before exporting, rather than manual GPU
selection. It exports `device: cuda, cuda_index: null`, so both fresh installations
and existing-installation training use the same executor as online Studio. On task
submission, the server chooses the visible GPU with the largest free memory using
`torch.cuda.mem_get_info`. It does not choose a GPU in the browser and does not
silently fall back to CPU. Manual selection still preserves an explicit GPU index.
The general Auto option retains its existing CPU/CUDA detection behavior.

