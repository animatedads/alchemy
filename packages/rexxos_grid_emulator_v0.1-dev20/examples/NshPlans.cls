/* NshPlans.cls -- NewShell's plans as a resident grid service (rexxos_grid_emulator v0.1-dev19).
   Architecture: Tom Dyer (12 Dec 2026: NewShell on an MI; plans that survive an MI kill).  Written by Claude
   (Opus 5.5).  The service class is NewShell's own (newshell_llm v0.1-dev14, src/ShellPlanService.cls); this file
   only names it for a SERVICE line.  It has no checkpoint, replication, retry or failover code. */
::requires "ShellPlanService.cls"
::class NshPlans public subclass NshPlanService
