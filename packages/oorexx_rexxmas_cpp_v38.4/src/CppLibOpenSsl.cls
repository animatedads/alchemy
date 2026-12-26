/* CppLibOpenSsl.cls - the digests of OpenSSL for programs that run on the Rexxmas C++ interpreter.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026.

   Since v38.2 this file holds no digest code. The contract and the provider are in the shared package
   oorexx_rexxmas_connector_openssl (RexxmasOpenSslConnector.cls), one implementation for C, C++ and Objective-C;
   the adapter is CppConnectorLibrary. This class only puts the two together under the name of v38.1.

   use:  e = .CppEngine~new; e~addLibrary(.CppLibOpenSsl~new); e~run(source, input)
         .CppLibOpenSsl~new(connector) takes another connector of the same contract, for a recorded or a native provider. */
::requires "CppConnectorLibrary.cls"
::requires "RexxmasOpenSslConnector.cls"

::class CppLibOpenSsl public subclass CppConnectorLibrary
::constant module_version "38.4"
::constant module_lastChanged "2026-12-26"
::method init
  numeric digits 40
  use strict arg connector = .nil
  if connector == .nil then connector = .OpenSslConnector~modelled
  self~init:super(connector)
