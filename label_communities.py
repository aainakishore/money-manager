import json
from pathlib import Path
from graphify.build import build_from_json
from graphify.cluster import score_all
from graphify.analyze import god_nodes, surprising_connections, suggest_questions
from graphify.report import generate

work_dir = Path('/Users/eptr6dj/IdeaProjects/money-manager')
out_dir = work_dir / 'graphify-out'

extraction = json.loads((out_dir / '.graphify_extract.json').read_text(encoding='utf-8'))
detection = json.loads((out_dir / '.graphify_detect.json').read_text(encoding='utf-8'))
analysis = json.loads((out_dir / '.graphify_analysis.json').read_text(encoding='utf-8'))

# Build graph
G = build_from_json(extraction, root=str(work_dir), directed=False)
communities = {int(k): v for k, v in analysis['communities'].items()}
cohesion = {int(k): v for k, v in analysis['cohesion'].items()}
tokens = {'input': extraction.get('input_tokens', 0), 'output': extraction.get('output_tokens', 0)}

# Create descriptive labels based on god nodes in each community
node_map = {n['id']: n.get('label', n['id']) for n in extraction['nodes']}

labels = {}
# Create labels for top 10 communities
sorted_comms = sorted(communities.items(), key=lambda x: len(x[1]), reverse=True)
for idx, (cid, nodes) in enumerate(sorted_comms[:10]):
    # Get top nodes by degree in this community
    top_nodes = sorted(nodes, key=lambda n: G.degree(n), reverse=True)[:3]
    top_labels = [node_map.get(n, n).split('_')[-1][:15] for n in top_nodes]
    label = ' & '.join(top_labels[:2])
    labels[cid] = label if label else f'Module {cid}'

# Fill in rest with generic labels
for cid in communities:
    if cid not in labels:
        labels[cid] = f'Community {cid}'

# Regenerate questions with real community labels
questions = suggest_questions(G, communities, labels)

# Generate report
report = generate(G, communities, cohesion, labels, analysis['gods'], analysis['surprises'],
                 detection, tokens, str(work_dir), suggested_questions=questions)
(out_dir / 'GRAPH_REPORT.md').write_text(report, encoding='utf-8')
(out_dir / '.graphify_labels.json').write_text(json.dumps({str(k): v for k, v in labels.items()},
                                                          ensure_ascii=False), encoding='utf-8')

print('Report updated with community labels')

