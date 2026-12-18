# Millisecond precision and placement leases

Based on zonal3 and the Library network7 precision helper. The allocator now
normalizes and compares authority timestamps with 30-digit arithmetic.
Capacity and heartbeat expiry, lease creation and renewal, and the wire
clock field retain adjacent milliseconds when callers use NUMERIC DIGITS 9.
Lease expiry remains bounded by capacity and current zoning authority.

The two new native tests exercise adjacent timestamps, exact expiry,
placement and renewal, including the capacity horizon. The zonal3 role and
shared StorageZoneBook contracts remain in place.

Local qualification used ooRexx 5.3.0 r13938 and repository dependency
sources. Eighteen native suites passed, including scoped authorization,
zoning and the real StorageZoneBook adapter. Native Crypto acceleration,
socket transport and estate emulator execution still require the Autobuild
and estate gates. No production deployment is asserted.
