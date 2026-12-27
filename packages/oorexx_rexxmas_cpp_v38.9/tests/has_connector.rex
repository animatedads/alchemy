/* has_connector.rex - exit 0 when the shared connector core and the OpenSSL connector can be loaded.
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2), 26 December 2026. */
signal on syntax name no
.context~package~loadPackage("RexxmasConnector.cls")
.context~package~loadPackage("RexxmasOpenSslConnector.cls")
exit 0
no: exit 1
