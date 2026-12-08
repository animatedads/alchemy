/* Optional estate host composition; require accepted AlchemyObject and
   Secured Dispatch dependency closure. Do NOT load this into query workers.
   Metadata/sealer/capability authority are supplied by the trusted host. */
::class DnsRepointSurface public subclass AlchemyObject
::method init
  expose handler
  use strict arg metadata,sealer,capabilityAuthority,commitAuthority,nudge
  self~init:super(metadata,sealer,capabilityAuthority)
  handler=.DnsRepoint~new(commitAuthority,nudge)
::method repoint protected
  expose handler
  use strict arg zone,policy,target,epoch,revision,digest
  return handler~repoint(zone,policy,target,epoch,revision,digest)
::requires 'AlchemyObject.cls'
::requires 'DnsRepoint.cls'
