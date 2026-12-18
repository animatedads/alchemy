# Brand UI v0.1-dev3

Native ooRexx development candidate for Brand Builder. Run `rexx brandui.rex 18765` and open http://127.0.0.1:18765/ on the same host. The supplied ooRexx 5.3.0 r13938 runtime and its oosockets package are required. Run `sh qualify.sh` for direct model and HTTP tests. Set REXX and PORT to override the test executable and port.

The draft model checks identifiers, printable ASCII names and expected revisions. A stale edit returns a conflict. Returned records are detached copies. Drafts live only in the process and disappear on restart. The listener binds loopback only. This preview has no authentication and must not be exposed to untrusted clients.

## Estate integration status

This candidate has no durable storage, LDAP authentication, Security Manager authorization, Wire dispatch, native HTTPS or Grid placement and recovery integration. Publication is denied. The direct tests do not establish estate readiness. An estate integration must use the actual service contracts and prove durable recovery, authorized access and sovereign placement through the Grid Emulator before deployment. Website Publisher remains a separate service.

## Qualification

Direct regression runs the ooRexx model and HTTP endpoint using the selected interpreter. The estate receiver must run it on r13938 with oosockets available. A passing result alone does not authorize deployment.

## Autobuild submission

Dev3 includes the required integration.json for the Git submission runner.
The dev2 submission was rejected before its tests ran because this file was absent.
The receiver owns the acceptance result. Publication of the source tree does not deploy the service.
