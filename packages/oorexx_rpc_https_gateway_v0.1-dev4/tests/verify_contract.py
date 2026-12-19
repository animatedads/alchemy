#!/usr/bin/env python3
"""Static source-gate; do not call this an ooRexx runtime regression."""
from pathlib import Path
root=Path(__file__).resolve().parents[1]
s=(root/'src/RpcHttpsJsonGateway.cls').read_text()
t=(root/'tests/test_gateway.rex').read_text()
required={
 'no raw-method reflection': "serviceRegistry~resolve(service,operation)",
 'reject callback binding': "entry~mode == 'CALLBACK'",
 'per-call policy': "authority~authorizeOperation(context~principal,service,operation,context~exchange)",
 'request auth': 'authority~authenticate(request,request~context)',
 'transport-bound identity': 'principal~requestId \\== request~context~requestId',
 'nonblank identity': "principal~identityId~strip == ''",
 'nonblank session binding': "principal~requestId~strip == ''",
 'TLS required': "when request~tlsProtocol == 'TLSv1.2'",
 'request byte cap': 'request~body~length > maximumBytes',
 'batch operation cap': 'maximumBatchEntries=64',
 'batch cap admission before dispatch': 'if \\self~batchWithinLimit(request~body) then return self~errorResponse(413',
 'existing JSON parser used for cap': 'protocol~codec~decode(wireText)',
 'missing context rejected': 'request~context == .nil',
 'notification no response': '.HttpResponse~empty(204)',
 'no caching': "response~header('Cache-Control','no-store')",
 'real protocol engine': '.JsonRpcDispatcher~new(registry,.JsonRpcCodec~new(maximumBytes))',
 'real service dispatch': 'dispatcher~invoke(service,operation,arguments,context)',
 'deny unauthorized': ".JsonRpcFault~new(-32001,'Permission denied')",
 'frozen routes': 'if \\registry~frozen then return self~errorResponse(503',
 'module scoped rpc core': "::requires 'RpcServiceCore.cls'",
 'module scoped JSON-RPC': "::requires 'JsonRpcFabric.cls'",
 'module scoped HTTPS': "::requires 'https_server.cls'",
}
for name, needle in required.items():
 assert needle in s, f'missing {name}'
for forbidden in ['~sendWith(', 'rpc~send(', 'openSSL', 'queue~put(', 'bind(']:
 assert forbidden not in s, f'forbidden architectural leakage: {forbidden}'
for case in ['authentication fail closed','blank identity rejected','empty exchange ID rejected','empty peer rejected','stale session binding rejected','unpublished method rejected','notification response','TLS required','context required','size limit','unsupported encoding','three operations exceed batch ceiling of two','oversize batch caused zero service effects','two operations accepted at limit','unauthenticated request denied before batch parsing']:
 assert case in t, f'missing test case: {case}'
print(f'PASS {len(required)} RPC HTTPS source invariants and 11 fixture cases (STATIC; no ooRexx execution)')
