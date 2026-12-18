/* Read-only SSC fixture. Isolated from real semantic source authority. */
::class RFOperatorFixtureSSC public
::method dispatch
  use strict arg operation,args,principal=''
  r=.directory~new;r['ok']=1;r['operation']=operation
  select
    when operation='source.history' then do
      rows=.array~new
      row=.directory~new
      row['revision_id']='rev-fixture-17';row['object_id']=args['object_id']
      row['state']='ACCEPTED';row['source_sha256']='FIXTURE_SHA_NOT_REAL'
      rows~append(row)
      r['revisions']=rows
    end
    when operation='source.objects_in' then do
      rows=.array~new
      row=.directory~new
      row['object_id']='oorexx://demo/ExampleClass'
      row['kind']='CLASS';row['revision_id']='rev-fixture-17'
      rows~append(row);r['objects']=rows
    end
    when operation='source.get_deployment_package' then do
      if args['deployment_id']='bad-missing-policy' then do
        nop
      end
      else if args['deployment_id']='bad-floating' then do
        r['resolution_policy']='latest-accepted-unless-pinned'
      end
      else r['resolution_policy']='sealed-deployment-exact-closure'
      if args['deployment_id']='bad-malformed-manifest' then r['manifest']='not-an-array'
      else if args['deployment_id']<>'bad-missing-manifest' then do
        rows=.array~new
        item=.directory~new
        item['deployment_id']=args['deployment_id'];item['object_id']='oorexx://demo/ExampleClass'
        item['revision_id']='rev-fixture-17';item['resolution']='sealed'
        rows~append(item)
        r['manifest']=rows
      end
      files=.directory~new;files['src/demo.cls']='FIXTURE_SOURCE_BYTES_NEVER_EXPOSE'
      r['files']=files
    end
    when operation='source.get_package' then do
      m=.directory~new;m['resolution']='fixture_accepted_only';m['exact_revision']='rev-fixture-17'
      r['manifest']=m;r['resolution_policy']='FIXTURE_ONLY'
      files=.directory~new;files['src/demo.cls']='/* fixture only */'
      r['files']=files
    end
    otherwise do;r['ok']=0;r['error']='FIXTURE_UNSUPPORTED';end
  end
  return r
