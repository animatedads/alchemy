# Rexx-tronics — intentions and experimental authority sphere

Sphere status: **development evidence / not an acceptance certificate**  
Component: Rexx-tronics (`rexxtronics/0.1`)  
Reviewed line: dev25–dev33 source candidate  
Source dev31 accepted by Autobuild. Source dev33 submitted for qualification.

## Purpose

Capture the semantic contracts and negative boundaries of Rexx-tronics' conversational virtual laboratory. This sphere documents how natural-language intentions become verifiable actions on real ooRexx objects without replacing the domain engines.

## Owned boundaries

| Concern | Owner | Rexx-tronics responsibility |
| --- | --- | --- |
| Parsing, ambiguity, readiness | ooRexx Intention Service (dev11 qualified reference) | Discover domain capabilities and execute only READY proposals |
| Circuit/device/instrument | Rexx-tronics | Authoritative electrical model and meter loading |
| Physical/mechanical evolution | Physics World | Consume physical state and observations; no duplicate solver |
| Dimensions and numeric comparison | Units / Maths | Preserve typed quantities; delegate RMS/spectrum/difference |
| Rewind/checkpoint | StateOfNationController and JPS | Register state participant; retain native checkpoint references |
| UI | Wire renderer | Project state, not own it |

## Development chronology

- **dev25**: finite-input-resistance `.VoltageMeter` and journalled meter movement; voltage measurement is a physical load, not a passive query.
- **dev26**: live discovery, native object targets, stale-generation rejection, READY-gated mutation.
- **dev27**: `RexxTronicsExperimentPlan`; validate all proposal targets before the first operation to avoid partial stale execution.
- **dev28**: CHECKPOINT and REWIND bound to the shared `StateOfNationController`; checkpoint remains a native object.
- **dev29**: dynamic MEASURE discovery for `VOLTAGE_METER`; capture native observation.
- **dev30**: typed RUN advances the registered electrical transient participant and captures a shared journal safe point.
- **dev31**: adds the offline estate test entry point and autobuild integration manifest. Core and Physics boundary suites passed locally on ooRexx 5.3.0 r13938. Autobuild source receipt: PASS. Estate emulator qualification remains pending. Typed voltage comparison is implemented in dev33; other quantities remain pending.

## Invariants

1. Discovery occurs against the live workspace, not remembered conversation state.
2. An intention target is the identical ooRexx object discovered, not a reconstructed name or DTO.
3. Any removed/replaced target invalidates the plan before mutation.
4. All effectful operations require the Intention Service READY decision plus domain revalidation.
5. Journal checkpoint and rewind use the existing controller; never create a Rexx-tronics-private rewind history.
6. Physical instruments load the circuit. Measuring must not silently change the experiment without an explicit instrument-connection operation.
7. Comparison requires compatible Units dimensions, measurement methods, time windows, excitation and solver assumptions.
8. A/B runs must begin from the same checkpoint and independently record all changed parameters.
9. A stale, ambiguous or unsupported action fails closed; no speculative execution.
10. The assistant's prose is not qualification evidence. A release requires actual runtime test receipts and hashes.

## Next qualification scenario

```text
discover bench + participants
checkpoint A
configure excitation E
RUN duration T using existing simulation authority
MEASURE meter M (typed quantity, sim-time, provenance)
rewind A via shared controller
change exactly parameter P (READY-gated)
configure identical excitation E
RUN same duration T
MEASURE meter M
COMPARE only after dimensional and experimental alignment checks
```

Expected negative tests: stale meter replacement; removed journal participant; mismatched dimension; unequal sample windows; absent READY; invalid checkpoint ownership; solver failure; partially executed proposal rejected before mutation.

## Publication and qualification

The dev31 source passed Autobuild. Receipt: `20261218T111200Z-CHATGPT-rexxtronics-dev31-8e41c2`.
The earlier sphere submission passed its test but publication failed because
its destination already existed. This revision uses a new versioned sphere path. The local r13938 run does not
establish estate emulator or registry integration qualification. Optional
catalogue suites require separate peer roots.

## Evidence

The Library dev30 archive SHA-256 is
`02c8313ff36f14f309d2b5d23b8076633c50d28496ea7f0f4e76ae78ffb0ebbb`.
The dev31 package retains its native RUN and journal implementation and adds
an offline qualification entry point and integration manifest.

## dev33 voltage comparison

The comparator converts typed voltage observations through Units and returns
candidate minus reference in volts. It rejects mismatched method, window,
excitation, solver and baseline identity, and rejects incompatible dimensions.
Context is caller-supplied and has not been independently verified. Local
r13938 full estate test runner passed. Source submission commit
`0299caec276be3f3d64df318a7e0fba9305b87a7` awaits its autobuild receipt.
Estate emulator qualification remains unverified.
