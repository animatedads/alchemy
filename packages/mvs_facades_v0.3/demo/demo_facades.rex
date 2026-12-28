/* Demo: PowerShell-shaped script submits JCL via REST; NAT break.
   The script below is what Invoke-RestMethod would send; here the
   gateway is called directly so the demo runs anywhere. */
say "PS> $jcl = Get-Content payroll.jcl -Raw"
say "PS> Invoke-RestMethod -Method Post -Uri https://tk5.lab:1443/zosmf/restjobs/jobs -Body (@{jcl=$jcl}|ConvertTo-Json)"
backend=.StubHerculesBackend~new
gw=.RestGateway~new(backend); gw~tlsRequired=.true; gw~token="demo-token"
h=.directory~new; h["x-scheme"]="https"; h["authorization"]="Bearer demo-token"
jcl="//PAYROLL JOB (ACCT),CLASS=A\n//STEP1 EXEC PGM=PAYCALC"
r=gw~handle("POST","/zosmf/restjobs/jobs",'{"jcl":"'jcl'","owner":"HERC01"}',"application/json","application/json",h)
say r["status"] r["body"]
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001/output","","","application/json",h)
say r["status"] r["body"]
say ""
say "-- somebody breaks the NAT rule on the switch --"
gw~linkUp=.false
r=gw~handle("GET","/zosmf/restjobs/jobs/JOB1001","","","application/json",h)
say r["status"] r["body"]
say ""
say "-- syslog forwarding of the same job --"
fw=.SyslogForwarder~new
fw~forward(.array~of("IEF403I PAYROLL - STARTED","IEF404I PAYROLL - ENDED - MAXCC=0000"),.true)
do c over fw~collector; say c["syslog"]; say "   "c["json"]; end
::requires "Facades.cls"
