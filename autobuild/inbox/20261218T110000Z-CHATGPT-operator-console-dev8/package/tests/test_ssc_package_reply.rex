/* Read-only SSC response contract tests. No live service is contacted. */
transport=.RFOperatorFixtureTransport~new
knowledge=.RFOperatorKnowledge~new(transport,.PackageReplyFixture~new)
r=knowledge~sscPackageManifest('valid')
call check r~ok,'valid package manifest'
call check \r~value~hasIndex('files'),'file map omitted'
r=knowledge~sscPackageManifest('missing-manifest')
call check r~code=='SSC_PACKAGE_MANIFEST_MISSING','missing manifest rejected'
r=knowledge~sscPackageManifest('missing-policy')
call check r~code=='SSC_PACKAGE_POLICY_MISSING','missing policy rejected'
r=knowledge~sscPackageManifest('null-manifest')
call check r~code=='SSC_PACKAGE_MANIFEST_MALFORMED','null manifest rejected'
r=knowledge~sscDeploymentManifest('padded-policy')
call check r~code=='SSC_DEPLOYMENT_NOT_SEALED','policy must match exactly'
say 'PASS RF_OPERATOR_SSC_PACKAGE_REPLY 5/5'
exit 0
check: procedure
 use strict arg ok,label
 if \ok then do; say 'FAIL' label; exit 1; end
 return
::class PackageReplyFixture
::method dispatch
 use strict arg operation,args,principal
 r=.directory~new
 r['ok']=1
 r['resolution_policy']='sealed-deployment-exact-closure'
 r['manifest']=.array~new
 selector=''
 if args~hasIndex('roots') then selector=args['roots'][1]
 select
   when selector=='missing-manifest' then r~remove('manifest')
   when selector=='missing-policy' then r~remove('resolution_policy')
   when selector=='null-manifest' then r['manifest']=.nil
   when args['deployment_id']=='padded-policy' then r['resolution_policy']='sealed-deployment-exact-closure '
   otherwise nop
 end
 return r
::requires '../src/RFOperatorFixtureTransport.cls'
::requires '../src/RFOperatorKnowledge.cls'
