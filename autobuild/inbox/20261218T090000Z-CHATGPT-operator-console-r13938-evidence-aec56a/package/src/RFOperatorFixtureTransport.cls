/* Clearly labelled fixture transport: never posts to live Rasen Falcon.
   Runtime fixture mode disables POST writes in RFOperatorWebController. */
::class RFOperatorFixtureTransport public
::attribute principal get
::attribute sent get

::method init
  expose principal rows sent
  principal='LOCAL-DEMO-OPERATOR'
  sent=.array~new
  rows=.array~new
  rows~append(self~item('REQ-00004217','AUTHORISATION','Confirm Sydney Harbour SLAM job','slam450','CLAUDE','Please confirm the scheduled validation job against the native ooRexx SLAM engine. No execution has started.','20261108T15:42:00',0))
  rows~append(self~item('REQ-00004212','JOB_CONFIRMATION','Approval to publish HTTPS deployment','https-server','CODEX','The native HTTPS test gateway is ready for operator acceptance. Confirm or decline deployment to the staging endpoint.','20261108T14:29:00',0))
  rows~append(self~item('REQ-00004205','QUESTION','Clarification: IMAP LDAP bind test','imap','CLAUDE','Can you confirm whether the operator test should use the dedicated LDAP identity and the two-inbox policy?','20261108T13:11:00',0))
  rows~append(self~item('REQ-00004199','RESULT','OGG seek regression evidence','spash','CODEX','Six seek tests complete. The 1 GiB OGG dataset was accessed by bounded ranges and no full download occurred.','20261108T11:05:00',1))
  rows~append(self~item('REQ-00004189','ENQUIRY','Website editorial handoff','rasenfalcon-website','CLAUDE','Do you want the new publishing manifest linked to the editorial review?','20261107T20:30:00',0))
  rows~append(self~item('REQ-00004172','APPROVAL_REQUEST','Confirm XTP security test window','xtp','CLAUDE','Requesting authorisation for a non-production network security test window.','20261107T18:15:00',1))

::method item
  use strict arg id,typ,subject,component,sender,body,when,read=0
  d=.directory~new
  d['requestId']=id;d['rootRequestId']=id;d['parentRequestId']=''
  d['requestType']=typ;d['subject']=subject;d['componentId']=component
  d['senderId']=sender;d['recipientId']='LOCAL-DEMO-OPERATOR'
  d['body']=body;d['occurredAt']=when;d['answeredByCaller']=0;d['readByCaller']=read
  return d

::method requestsList
  expose rows
  use arg unreadOnly=.false
  return .RFOperatorResult~success(rows,'FIXTURE_ONLY')

::method requestReply
  use strict arg requestId,body,requestType
  return .RFOperatorResult~failure('FIXTURE_WRITES_DISABLED')

::method markRead
  use strict arg requestId
  return .RFOperatorResult~failure('FIXTURE_WRITES_DISABLED')

/* The same read contracts as the live project adapter, using clearly fake rows. */
::method invoke
  use strict arg toolName,args
  select
    when toolName='project.components.list' then do
      rows=.array~new
      rows~append(self~sphere('sphere:slam450-navigation','slam450-navigation','SLAM450 navigation',5,2))
      rows~append(self~sphere('sphere:oorexx-smtp-secure-stack','oorexx-smtp-secure-stack','SMTP secure stack',3,1))
      rows~append(self~sphere('sphere:semantic-source-control','semantic-source-control','Semantic Source Control',4,0))
      out=.directory~new;out['components']=rows;out['count']=rows~items
      return .RFOperatorResult~success(out,'FIXTURE_SPHERES')
    end
    when toolName='sphere.check' then do
      out=.directory~new
      out['sphereId']=args['sphereId']
      out['status']='FIXTURE_ONLY'
      out['selectedSource']='LOCAL_EXAMPLE_NOT_RESOLVED'
      out['sourceSha256']='NOT_A_REAL_SOURCE_HASH'
      out['message']='Illustrative sphere; live Gopher resolution not attempted.'
      return .RFOperatorResult~success(out,'FIXTURE_GOPHER')
    end
    otherwise return .RFOperatorResult~failure('FIXTURE_TOOL_NOT_ALLOWED')
  end

::method sphere
  use strict arg id,sphereId,title,requestCount,unreadCount
  row=.directory~new
  row['componentId']=id;row['sphereId']=sphereId
  row['name']=title;row['requestCount']=requestCount
  row['unreadRequestCount']=unreadCount
  return row

::requires 'RFOperatorMailbox.cls'
