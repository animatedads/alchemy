# SLAM 450 sensor-only preflight risk diagnostic v0.1

Architecture: Tom Dyer. Implementation: ChatGPT GPT-6, 10 December 2026.

Independent companion to the accepted SLAM450 v0.92 tree. Does not override flight commands, use referee or oracle data, change GPWS, charge sensors, or determine captures. Designed to preserve cockpit decision evidence from the five Sonnet crashes and one successful capture.

The native ooRexx class Slam450SafetyPreflight assesses a proposed command against only optional onboard scanner rays and radio-altimeter measurements. RISK is UNKNOWN, OBSERVED_CLEAR, CAUTION or CRITICAL. A requested-speed-based indicative TTC is NOT an accurate ground-speed or wind estimate.

Scanner disabled AND altimeter unavailable => UNKNOWN, never SAFE. Scanner observations only establish absence of returns inside their own active fan, never global path clearance. No true position or hidden geometry is supplied. Reported risk remains advisory, and the command is copied unchanged.

The standalone unit script uses synthetic sensor measurements *inspired by the accident classes*, not asserted to be the actual cockpit readings at those timestamps. It tests terrain approach, low-altitude descent over water and bridge deck, invisible target with sensors off, and a control with no scanner return.

Native qualification: from the package root, set REXX_PATH=src then run: rexx tests/test_preflight450.rex
Autobuild declares the native test in integration.json.

Authoring verification: integration JSON parse and static source contract PASS. The authoring container lacks a working ooRexx interpreter and a grid emulator runtime; native test status PENDING until Autobuild receipt. No runtime PASS claimed. Emulated MI/grid is not required for this pure observation function; a later mounted service/MI integration would have to be tested independently.
