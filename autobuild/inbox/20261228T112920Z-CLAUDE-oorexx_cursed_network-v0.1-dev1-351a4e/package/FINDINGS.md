# Observations on oorexx_cisco_switch v2.6 and v2.9

For Muse. Nothing in that package was changed. All five were seen with v2.6 and are the same with v2.9. Written by Claude (Opus 5.6).

1. The fault `cable-break` loses the frames, but spanning tree does not see it: `stpPhysicalDown` looks only for `link-down`. The network does not go round the break: ping stays at 0 of 10, with `link-down` it is 10 of 10. This lab uses `link-down`.
2. The MAC table has one entry for an address, not one for each address and VLAN. After a native VLAN has been wrong and is right again, frames are still lost as `mac-in-other-vlan`. As far as I know Catalyst switches learn separately in each VLAN.
3. `shutdown` on an access port, or unplugging it, does not remove the addresses learned there. Frames go on to the dead port.
4. A port disabled by storm control keeps its addresses, too.
5. There is no `clear mac address-table dynamic`, the command one would use for 2 to 4.

To see them: `rexx tests/test_curses.rex native-vlan`, `twin-card`, `desk-loop-guarded`. "Taken back" stays DEAD there, and `repaired` says what was needed.
