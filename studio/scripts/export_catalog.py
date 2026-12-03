"""Build the versioned, public browser catalog. Run from the repository root."""
import json
import subprocess
from pathlib import Path

from studio.backend.config import ENGINE_ROOT
from refconfig import CType, RefConfig
from studio.backend.registry.registry import get_catalog
from studio.backend.registry.metadata import MODEL_ARCHETYPES
from studio.backend.templates.templates import get_templates
from studio.backend.resource_catalog import LM_MODELS, TOKENIZERS, XMIND_LANGUAGES, resource_args, item_checkpoint
from studio.backend.dataset_inputs import resolve_item_inputs
from studio.backend.schemas.graph import GraphJson, GraphNode


def build():
    root = Path(__file__).resolve().parents[2]
    catalog = get_catalog().model_dump(mode='json')
    resources = {}
    # Export backend-resolved previews, including encoder-dependent column filters.
    preview_modes = {'default': None, 'external_dataset': None, 'external_item': 'item.externalhf'}
    for item in catalog['components']:
        checkpoint = item_checkpoint(item.get('meta_value') or '') if item['role'] == 'item_encoder' else None
        if checkpoint:
            preview_modes.setdefault(checkpoint, item['id'])
    for spec in catalog['components']:
        if spec['role'] != 'dataset':
            continue
        defaults = {p['name']: p['default'] for p in spec['parameters']}
        data = defaults.get('data_config')
        if not data:
            continue
        for lm in TOKENIZERS:
            embed = ('bertbase' if lm == 'bert' else 'opt' if lm.startswith('opt') else 'llama' if lm.startswith('llama') else lm)
            for lang in (XMIND_LANGUAGES if data.endswith('/xmind.yaml') else ('cmn',)):
                variables = resource_args(data, lm, lang)
                cfg = RefConfig().add(CType.SMART, data=data, embed=f'config/embed/{embed}.yaml', **variables).parse()
                if lm.startswith('opt'):
                    for entry in cfg['embed'].get('embeddings') or []:
                        entry['vocab_name'] = lm
                previews = {}
                for mode, item_component in preview_modes.items():
                    params = {'data_config': data, 'lm': lm, 'lang': lang}
                    if mode == 'external_dataset':
                        params['token_source'] = 'external_hf'
                    nodes = [GraphNode(id='dataset', component=spec['id'], params=params)]
                    if item_component:
                        nodes.append(GraphNode(id='item', component=item_component))
                    preview = resolve_item_inputs(GraphJson(nodes=nodes), cfg['data'], cfg['embed'], data, use_override=False)
                    previews[mode] = {key: preview[key] for key in ('defaults', 'columns')}
                resources[f'{data}|{lm}|{lang}'] = {'data': cfg['data'], 'embed': cfg['embed'], 'dataset_inputs': previews}
    templates = [{k: v for k, v in t.items() if k != 'load_kwargs'} for t in get_templates()]
    revision = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=root, text=True).strip()
    result = dict(schema_version=1, revision=revision, engine_revision=subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ENGINE_ROOT, text=True).strip(), catalog=catalog, templates=templates,
                  resources=resources, archetypes=MODEL_ARCHETYPES, lm_models=LM_MODELS,
                  references={str(p.relative_to(ENGINE_ROOT)): p.read_text() for p in (ENGINE_ROOT / 'config/model').rglob('*.yaml')})
    target = root / 'studio/frontend/public/catalog.json'
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(json.dumps(result, ensure_ascii=False, separators=(',', ':')) + '\n')
    from studio.backend.api.export import export_graph
    parity = {t['id']: export_graph(GraphJson.model_validate(t['graph'])) for t in templates if t.get('available') and t.get('graph')}
    (root / 'studio/frontend/src/runtime/parity.json').write_text(json.dumps(parity, ensure_ascii=False, separators=(',', ':')) + '\n')
    print(f'Exported {len(catalog["components"])} components, {len(templates)} templates, {len(resources)} resource presets')


if __name__ == '__main__':
    build()
