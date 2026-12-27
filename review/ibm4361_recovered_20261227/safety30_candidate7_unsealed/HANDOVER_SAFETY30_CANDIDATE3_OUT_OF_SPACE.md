# Safety30 candidate3 — out-of-space continuation handover

Status: **UNSEALED candidate**. This is a continuity package, not a promoted Safety30 checkpoint.

## Authority / corpus
- Continue from sealed Safety29 semantics plus the Safety30 candidate work in this tree.
- Jay Maynard February 2003 turnkey OS/360 MVT remains the authority guest trajectory.
- Exact IPL member: `os360mvt/dasd/mvtres.350`, emulated unit X'0350'.
- MVTRES.350 SHA-256: `095b44517a85bfdd65764d22af8378e30c1437cd8539ed582e1eb45fea7c5b49`.
- Do not substitute OS360RICK1 or another OS/360/MVT corpus.

## Current finding
The Safety29 long run is demonstrably periodic rather than crashed: a dominant ~5.5M-instruction macro-cycle was observed, with the landmark `IA=018AAA / PSW=0004000B50018AAA` recurring in alternating ~1.2M and ~4.3M legs in the later run. `status=OK` remained set and no operator-visible console output appeared in that run.

Safety30 instrumentation materially changed the picture. With Jay's additional DASD topology and I/O-attempt accounting, the guest performs a broad device scan. The current evidence shows many TIOs returning CC3 on unattached units, and real TIO/SIO activity against attached 0351 and 0352. In the bounded candidate run, no 3215 or 3270 console write/read request had yet occurred. Do not claim that MVT is already waiting on a console READ INQUIRY until a real console CCW proves it.

Representative evidence:
- `evidence/mvt_safety30_wait_trace.log`
- `evidence/mvt_safety30_loop_capture.log`
- `evidence/mvt_safety30_3270_attention_boot.log`
- `evidence/safety30_candidate3_focused_qualification.log`

## Operator-console direction
The 3215/1052 model must behave as a real channel device, not a host-side boot shortcut. Hercules reference behavior confirms the important sequence:
1. WRITE CCW emits guest console text.
2. READ INQUIRY (0x0A) waits for keyboard input when no buffered input exists.
3. Host/operator input is converted to EBCDIC and either wakes the pending read or raises unsolicited device attention.
4. Completion/status then returns through ordinary channel/I/O-interrupt semantics.

Safety30 candidate contains operator/3270 experiments and documentation. Preserve them, but do not fake successful console I/O or inject memory behind the guest's back.

## Logging API reminder
Do **not** grow a competing emulator telemetry subsystem. We already have the ooRexx Logging API/framework. The next continuation should route structured emulator evidence through that API (current qualified baseline previously identified as `oorexx_logging_v0.7.zip`, unless a newer qualified authority package is explicitly supplied).

Recommended structured event families:
- `s370.ipl.phase`
- `s370.io.attempt`
- `s370.io.complete`
- `s370.io.interrupt`
- `s370.console.write`
- `s370.console.read_request`
- `s370.console.operator_input`
- `s370.cpu.external_interrupt`
- `s370.cpu.loop_landmark`

Keep the existing human-readable PROGRESS/IO_COUNT logs as a renderer/sink, not as the sole authoritative data model.

## Immediate next work
1. Integrate the Logging API seam into Safety30 instrumentation without changing guest semantics.
2. Continue the Jay-topology A/B run long enough to reach the Safety29 loop region, retaining per-device TIO/SIO/TCH counts and condition codes.
3. Capture the first genuine 3215/3270 console CCW if one occurs; only then implement/drive operator input through normal device/channel semantics.
4. If the 5.5M loop persists with no relevant console/device wait, inspect timer/external-interrupt eligibility next. The CPU timer architectural request is X'1005' whenever the CPU timer is negative, subject to the external mask and CR0 subclass mask.
5. Keep Safety30 unsealed until a reproducible behavioural advance is qualified.

## Qualification state at handoff
- `bash -n` passed for every top-level `.sh` runner in this tree at package time.
- Existing focused candidate evidence records PASS for: `test_3270_console`, `test_1403_printer`, `test_3215_request_attention`, `test_3215_console`, and `test_cpu_tch`.
- The ooRexx compiler/runtime used for the prior qualification was no longer mounted in the packaging environment, so no fresh Rexx compile sweep was claimed at final packaging time.

This package exists specifically to preserve the current implementation/evidence state across chat compaction/out-of-space handoff.
