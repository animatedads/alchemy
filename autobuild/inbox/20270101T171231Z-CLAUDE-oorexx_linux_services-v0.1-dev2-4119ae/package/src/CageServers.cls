/* CageServers.cls -- virtual Linux servers as a kind of machine of a Steel Cage.
 * Architecture: Tom Dyer. Coding: Claude (Opus 5.6), 1 January 2027.
 * In a model:   uses CageMachines.cls
 *               uses CageServers.cls
 *               server NAME ... openSUSE Leap 15.6. Nice pam ssh apache. Naughty docker comma.
 */
.SteelCage~kind("server", .CageServer)
::requires "CageMachines.cls"
::requires "ServerMachine.cls"
::class CageServer public subclass CageLinuxPC
::constant module_version "0.1-dev2"
::constant module_lastChanged "2027-01-01"
::method kind; return "server"
::method standard; return "Debian 12. Nice pam ssh sudo cron."
::method about; return "a Linux server with its services"
