/* Legacy raw CLI is not an estate-authenticated Storage ingress.
 * It deliberately refuses startup before touching source paths, credentials,
 * queues or sockets. Construct the server through StorageZoneSecured.cls
 * with a verified peer/resource binding and the site security authority. */
say "SECURED_INGRESS_REQUIRED: use host-owned StoragePeerSecuredIngress with verified zoning authority"
exit 7
