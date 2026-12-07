"""Build human and JSON documentation from the two canonical PSV files.
No network. Not a deployment configuration generator or runtime dependency.
Run with --check to assert that the checked-in generated artifacts agree.
"""
import argparse
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent
FIELDS = ('service_id', 'evidence_status', 'source_urls', 'base_endpoint_template',
          'authentication', 'registration_fields', 'representative_routes',
          'request_response_mapping', 'lifecycle', 'metering_vector', 'custody_qualification')
DISCOVERY = ('service_id', 'provider', 'candidate_operations', 'protocol_family',
             'credential_kind', 'discovery_source')


def read_psv(file, fields):
    rows = {}
    for line in (ROOT / file).read_text().splitlines():
        if not line or line.startswith('#'):
            continue
        values = line.split('|')
        assert len(values) == len(fields), (file, values[0], len(values))
        assert all(v.strip() for v in values) and values[0] not in rows, (file, values[0])
        rows[values[0]] = dict(zip(fields, values))
    return rows


def build():
    catalogue = read_psv('providers.psv', DISCOVERY)
    details = read_psv('api-provider-details.psv', FIELDS)
    assert set(catalogue) == set(details) and len(details) == 79
    records = []
    for key, discovery in catalogue.items():
        row = discovery | details[key]
        row['source_urls'] = row['source_urls'].split()
        row['candidate_operations'] = row['candidate_operations'].split()
        assert all(u.startswith('https://') for u in row['source_urls'])
        row['dispatch_authorized'] = False
        records.append(row)
    assert sum(r['evidence_status'] == 'DOCUMENTED' for r in records) == 77
    assert sum(r['evidence_status'] == 'ESTATE' for r in records) == 2
    summary = dict(services=len(records), provider_identities=len({r['provider'] for r in records}),
                   external_documented=77, internal_estate=2, live_qualified=0,
                   candidate_operations=len({op for r in records for op in r['candidate_operations']}))
    result = {'schema': 'cornerman.provider-api-reference/0.2', 'research_date': '2026-12-07',
              'scope': 'Public documentation for representative operations, never authorizes dispatch.',
              'summary': summary, 'services': records}
    md = ['# Cornerman — provider API reference', '',
          'Research snapshot: 7 December 2026. Architecture: Tom Dyer. Research and documentation: ChatGPT.', '',
          f"**{summary['services']} services · {summary['provider_identities']} provider identities · {summary['candidate_operations']} candidate operation types.**",
          '', '77 external service records have representative official API documentation; two internal estate records describe internal placement interfaces. No live account or deployment is qualified by this report.',
          '', '**DOCUMENTED** means official sources were consulted for representative operations; it does not certify every discovery capability, API version, model, tariff, or endpoint. Not an exhaustive provider or model list. **ESTATE** means internal interface to be bound to the current estate package. Exact deployment contracts must be verified, including version-specific optional features. Endpoints below are templates/examples, not an egress allowlist.',
          '', 'All tariffs, quota limits, model entitlements, processing locations and retention controls are account-specific and must be verified and dated before the gateway can authorise work. No API keys are present. A key is not consent. A provider can be registered without permitting any payload egress. See CUSTODY_EVIDENCE.md in the package.',
          '', '## Index', '', '| Service | Candidate capability | Reference status |', '|---|---|---|']
    for r in records:
        md.append(f"| [{r['provider']} — {r['service_id']}](#{r['service_id']}) | {' · '.join(r['candidate_operations'])} | {r['evidence_status']} |")
    for r in records:
        md.extend(['', f"## {r['service_id']}", '', f"**{r['provider']}** — {r['evidence_status']}; {r['protocol_family']}", '',
                   f"- **Candidate tasks:** {', '.join(r['candidate_operations'])}.",
                   f"- **Endpoint template:** `{r['base_endpoint_template']}`.",
                   f"- **Auth:** `{r['authentication']}`.",
                   f"- **Required registration metadata:** {r['registration_fields']}.",
                   f"- **Representative operations:** `{r['representative_routes']}`.",
                   f"- **Request/result contract:** `{r['request_response_mapping']}`.",
                   f"- **Lifecycle:** {r['lifecycle']}.",
                   f"- **Billing units to verify:** {r['metering_vector']}.",
                   f"- **Data-zone gate:** {r['custody_qualification']}",
                   '- **Official references:**'])
        md.extend(f"  - [{u}]({u})" for u in r['source_urls'])
    return {'provider-api-details.json': json.dumps(result, indent=2, ensure_ascii=False)+'\n',
            'PROVIDER_API_REFERENCE.md': '\n'.join(md)+'\n'}


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    for name, payload in build().items():
        if args.check:
            assert (ROOT / name).read_text() == payload, f'{name} differs from canonical PSV'
        else:
            (ROOT / name).write_text(payload)
    print('PASS reference generation/parity (79 service IDs, 77 documented, 2 estate)')
