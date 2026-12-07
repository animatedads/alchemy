/* Sealed estate-native admission surface for the qualification NOC.
 * The host admits READ through ApplicationAuthorization dev4; there is
 * no application role check or client-controlled clock, target or scope.
 * Never admit a production collector through this fixture-only class.
 */
::class KeynoteNocReadSurface public subclass AlchemyObject
::method init
  expose model clockProvider
  use strict arg sealer,authority,model,clockProvider
  if \model~isA(.KeynoteNocReadModel) then raise syntax 93.900 array('Qualification model required')
  metadata = .directory~new
  metadata['PURPOSE'] = 'Read-only synthetic NOC qualification surface'
  metadata['PACKAGE_VERSION'] = '0.1-dev4'
  metadata['AUTHORSHIP'] = .array~of('CHATGPT')
  metadata['STANDARDS'] = .array~of('ALCHEMY_SECURED_DISPATCH')
  metadata['DESIGN_LIMITATIONS'] = .array~of('QUALIFICATION_FIXTURE_ONLY','NO_LIVE_TELEMETRY')
  self~init:super(metadata,sealer,authority)
::method read protected
  expose model clockProvider
  use strict arg
  return .JSON~toJson(model~project(clockProvider~currentInterval))
::requires 'AlchemyObject.cls'
::requires 'KeynoteNocReadModel.cls'
::requires 'json.cls'
