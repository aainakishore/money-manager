#!/usr/bin/env python3
"""Build knowledge graph for money-manager project"""

import json
import sys
from pathlib import Path

def build_graph():
    work_dir = Path('/Users/eptr6dj/IdeaProjects/money-manager')
    out_dir = work_dir / 'graphify-out'

    # Read extraction
    extract_file = out_dir / '.graphify_extract.json'
    if not extract_file.exists():
        print("ERROR: .graphify_extract.json not found")
        return False

    extract = json.loads(extract_file.read_text(encoding='utf-8'))

    # Read detection
    detect_file = out_dir / '.graphify_detect.json'
    if not detect_file.exists():
        print("ERROR: .graphify_detect.json not found")
        return False

    detect = json.loads(detect_file.read_text(encoding='utf-8'))

    # Import graphify
    try:
        from graphify.build import build_from_json
        from graphify.cluster import cluster, score_all
        from graphify.analyze import god_nodes, surprising_connections, suggest_questions
        from graphify.report import generate
        from graphify.export import to_json
    except ImportError as e:
        print(f"ERROR: Could not import graphify: {e}")
        return False

    try:
        # Build graph
        G = build_from_json(extract, root=str(work_dir), directed=False)

        # Check for empty graph
        if G.number_of_nodes() == 0:
            print('ERROR: Graph is empty - extraction produced no nodes.')
            return False

        # Cluster
        communities = cluster(G)
        cohesion = score_all(G, communities)
        tokens = {
            'input': extract.get('input_tokens', 0),
            'output': extract.get('output_tokens', 0)
        }
        gods = god_nodes(G)
        surprises = surprising_connections(G, communities)
        labels = {cid: f'Community {cid}' for cid in communities}
        questions = suggest_questions(G, communities, labels)

        # Export graph
        wrote = to_json(G, communities, str(out_dir / 'graph.json'))
        if not wrote:
            print('ERROR: refused to shrink graph.json')
            return False

        # Generate report
        report = generate(G, communities, cohesion, labels, gods, surprises,
                         detect, tokens, str(work_dir), suggested_questions=questions)
        (out_dir / 'GRAPH_REPORT.md').write_text(report, encoding='utf-8')

        # Save analysis
        analysis = {
            'communities': {str(k): v for k, v in communities.items()},
            'cohesion': {str(k): v for k, v in cohesion.items()},
            'gods': gods,
            'surprises': surprises,
            'questions': questions,
        }
        (out_dir / '.graphify_analysis.json').write_text(
            json.dumps(analysis, indent=2, ensure_ascii=False), encoding='utf-8')

        print(f'Graph: {G.number_of_nodes()} nodes, {G.number_of_edges()} edges, {len(communities)} communities')
        return True

    except Exception as e:
        print(f"ERROR during graph build: {e}")
        import traceback
        traceback.print_exc()
        return False

if __name__ == '__main__':
    success = build_graph()
    sys.exit(0 if success else 1)

