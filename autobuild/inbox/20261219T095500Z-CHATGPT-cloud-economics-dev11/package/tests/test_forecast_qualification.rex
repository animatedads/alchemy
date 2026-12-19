/* Native ooRexx r13938 and estate-emulator portable forecast acceptance. */
numeric digits 30
forecast=.CloudForecastQualification~new
history=.array~new
now=1800000000
/* Falling tariff, regular observations; out-of-sample skill must exceed a
 * fixed persistence baseline. No generated sample is beyond cutoff. */
do i=1 to 20
  s=.directory~new
  s['id']='node-uk'; s['ts']=now+i*3600
  s['rate']=(0.80-i*0.01)
  history~append(s)
end
r=forecast~evaluate('node-uk',history,3600,now+20*3600)
call must r['status']='QUALIFIED','trend beats persistence on unseen price points: '||r['status']||' '||r['skill']
call must r['skill']>=0.05,'numeric backtest advantage recorded'
call must r['folds']>=5,'five held-out folds'
call must r['prediction']<0.61,'trend lower than final sample'
call must r['mode']='PAPER_ONLY','not price entitlement'
/* Shuffled arrival order does not leak future prices. */
shuffled=.array~new
do i=20 to 1 by -1; shuffled~append(history[i]); end
q=forecast~evaluate('node-uk',shuffled,3600,now+20*3600)
call must q['status']='QUALIFIED','arrival order irrelevant'
call must abs((q['skill']+0)-(r['skill']+0))<0.000000001,'stable held-out error regardless ordering'
/* A future cheap quote must never be included in a historical backtest. */
s=.directory~new; s['id']='node-uk'; s['ts']=now+21*3600; s['rate']=0.01
shuffled~append(s)
q=forecast~evaluate('node-uk',shuffled,3600,now+20*3600)
call must q['status']='QUALIFIED','future sample excluded'
call must abs((q['prediction']+0)-(r['prediction']+0))<0.000000001,'future quote cannot leak'
/* Colliding timestamps and malformed samples are not independent history. */
shuffled~append(history[20])
q=forecast~evaluate('node-uk',shuffled,3600,now+20*3600)
call must q['status']='INVALID_HISTORY','duplicate timestamp rejected'
shuffled~remove(shuffled~items)
bad=.directory~new; bad['id']='node-uk'; bad['ts']=now; bad['rate']='-1'
shuffled~append(bad)
q=forecast~evaluate('node-uk',shuffled,3600,now+20*3600)
call must q['status']='INVALID_HISTORY','negative tariff rejected'
/* Flat prices cannot be 'beaten' by self-generated trend. */
flat=.array~new
do i=1 to 20
 s=.directory~new; s['id']='flat'; s['ts']=now+i*3600; s['rate']='0.2500'; flat~append(s)
end
q=forecast~evaluate('flat',flat,3600,now+20*3600)
call must q['status']='NO_PREDICTIVE_SKILL','flat market is no trading edge'
/* Insufficient and irregular historical data cannot authorize a wait. */
few=.array~new
do i=1 to 5; few~append(history[i]); end
q=forecast~evaluate('node-uk',few,3600,now+20*3600)
call must q['status']='INSUFFICIENT_HISTORY','small history rejected'
irregular=.array~new
do i=1 to 20
 s=.directory~new; s['id']='bad-cadence'; s['ts']=now+i*7200; s['rate']=0.80-i*0.01; irregular~append(s)
end
q=forecast~evaluate('bad-cadence',irregular,3600,now+40*3600)
call must q['status']='IRREGULAR_SAMPLING','missing horizon matched outcomes rejected'
/* Caller controls the exact hold gate; historical data alone never suffices. */
job=.CloudEconomicIO~read(arg(1)||'/fixtures/jobs.tsv')[2]
offers=.CloudEconomicIO~read(arg(1)||'/fixtures/offers.tsv')
job['delay']='3600'; job['deadline']='1810000000'
job['spot']='1'
job['budget']='10'
q=.CloudEconomicsPlanner~new~plan(job,offers,1791000000,flat,forecast)
call must q['status']='PAPER_BUY','underqualified model must not cause wait'
say 'PASS walk-forward qualification, forecast provenance and fail-closed guard (native ooRexx)'
exit 0
must:
 use arg condition,detail
 if \condition then do; say 'FAIL' detail; exit 1; end
 return
::requires 'CloudEconomics.cls'
::requires 'CloudForecastQualification.cls'
