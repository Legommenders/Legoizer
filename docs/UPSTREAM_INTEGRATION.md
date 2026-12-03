# Upstream v2.2 Integration Record

Algorithm upstream: `Legommenders/Legommenders`; default branch: `master`; integration baseline: `05b64ba963ba2226b1fe39bcc82e2488740cc925`.

## Structure and preserved functionality

The Studio frontend and backend remain in this project; algorithms, original configurations, data and weights live in the sibling `../Legommenders` directory. Preserved features include the External HF encoder, MIND Demo/xMIND configurations, GloVe vocabulary handling, optional `.data` parsing and metric parameter validation. Integrated upstream features include the training loop, gradient accumulation and schedulers, BF16, Transformer loading/forward passes/caching, native GLM-4 support, metadata tools and regression tests. IISAN validation of positive layer strides is also preserved.

## Dependency reconciliation

Dependencies were reconciled using the newer local or upstream requirements, rather than the latest package-index releases. PyTorch 2.9.1+cu128, Transformers 5.22.2, NumPy 1.26.4, Pandas 1.5.3, Accelerate 1.15.0 and Hugging Face Hub 2.4.0 retain their previous versions. PEFT changed from local version 0.21.2 to the upstream minimum of 0.22.0; requirements and constraints now agree. PEFT was the only difference between the before/after `pip freeze` outputs. `pip check` and offline dependency preflight checks passed.

## Branches and exports

The local algorithm branch was changed to `master`, tracking `origin/master`. Studio remains on `main`. The one-command installer and CI default to engine `master` and Studio `main`. The static component catalog and algorithm metadata were regenerated.

The new `train.fast` setting is preserved through Graph JSON and exported as `exp.policy.fast`. It defaults to disabled and requires a CUDA GPU with native BF16 support when enabled. The CLI also supports the upstream `--fast true` option.

## Validation

- Studio backend and upstream tests: 234 passed, 1 skipped, plus 7 passing subtests. The skipped test lacked a raw MIND path in the optional `.data` file; real API training below separately verified the data preparation pipeline.
- Frontend: 284 passed; production build succeeded.
- The local strict FP32 cache test uses the same dtype as the FP32 test model and retains the original strict error tolerances. Upstream initialization and BF16 cache behavior are covered separately by the upstream Transformer tests.
- Real MIND Demo/NAML runs used seed=2023, 1 epoch and gradient accumulation of 3. CPU, GPU FP32 and GPU BF16 runs all completed and produced metrics.

| Scenario | Run ID | Status | GAUC | MRR | NDCG@10 |
|---|---|---|---:|---:|---:|
| cpu | 123f0869312c | completed | 0.5834 | 0.2092 | 0.2893 |
| cuda-fp32 | 8d955860a1fa | completed | 0.5819 | 0.2086 | 0.2869 |
| cuda-bf16 | df877742b8d4 | completed | 0.5814 | 0.2093 | 0.2864 |

These tests validate a small-scale pipeline using real data; they do not evaluate performance across all datasets or full large models. Run records, generated configurations and results are stored in `studio/backend/workspace`.

Background CLI training from an exported package also completed: `370b78604202`. The result ZIP was verified to contain the run record, four configuration files, `stdout.log` and metric CSV files.

## Git and rollback

This section preserves the state and backup locations at integration time; it does not describe the current directory Git state. Studio can start an independent history from the reviewed current source. Runtime functionality does not depend on the original combined repository Git history.

The integration was retained as workspace file changes, without a commit or push. `UPSTREAM_REVISION` records the integrated upstream SHA; before committing the merge, Git ahead/behind counts still reflect the original divergent history. Source, Git state and the previous Python environment were backed up at:

`/data/zhanghn/projects2/integration-backup-20261203-101553`

The original combined project at `/data/zhanghn/projects/Legoizer` was left unchanged.
