# origin_api.py : HMRC's Trade Tariff API for registered users. TRADE_TARIFF_KEY names a curl configuration file (mode 600) that asks the token endpoint
#  https://auth.id.trade-tariff.service.gov.uk/oauth2/token with grant_type, client_id and client_secret. Keys: https://hub.trade-tariff.service.gov.uk
#  curl reads the key; it and the token are never printed, and neither belongs in a package. Architecture: Tom Dyer. Code: Claude (Opus 5.6), 2027-01-01.
import json,subprocess,time,threading,os,urllib.request,urllib.error
L=threading.Lock(); T={'t':None,'end':0}; B={'next':0.0}; N={'n':0,'429':0,'bad':0}
GAP=60/600                                    # 600 a minute; the limit is 750
def token():
    with L:
        if time.time()>T['end']-120:
            r=subprocess.run(['curl','-K',os.environ['TRADE_TARIFF_KEY']],capture_output=True,text=True).stdout
            try: d=json.loads(r)
            except Exception: raise SystemExit('no token: answer of %d characters'%len(r))
            if 'access_token' not in d: raise SystemExit('no token: '+str(d.get('error')))
            T['t']=d['access_token']; T['end']=time.time()+int(d.get('expires_in',3600))
        return T['t']
def get(h,c,uk='uk'):
    for k in range(6):
        t=token()
        with L: w=max(B['next'],time.time()); B['next']=w+GAP; N['n']+=1
        time.sleep(max(0,w-time.time()))
        q=urllib.request.Request('https://api.trade-tariff.service.gov.uk/%s/api/rules_of_origin_schemes/%s/%s'%(uk,h,c),headers={'Authorization':'Bearer '+t,'Accept':'application/vnd.hmrc.2.0+json','User-Agent':'oorexx-trade-tariff'})
        try: return json.loads(urllib.request.urlopen(q,timeout=60).read())
        except urllib.error.HTTPError as e:
            if e.code==429: N['429']+=1; time.sleep(20*(k+1)); continue
            if e.code in(401,403): T['end']=0
            if e.code==404: return {'data':[],'included':[]}
            N['bad']+=1; time.sleep(3*(k+1))
        except Exception: N['bad']+=1; time.sleep(3*(k+1))
    return None
