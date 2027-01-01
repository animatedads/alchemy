import json,subprocess,sys,time
def get(h,c,xi=''):
    r=subprocess.run(['curl','-sS','--max-time','40','https://www.trade-tariff.service.gov.uk/%sapi/v2/rules_of_origin_schemes?heading_code=%s&country_code=%s'%(xi,h,c)],capture_output=True,text=True).stdout
    try: return json.loads(r)
    except Exception: return {}
def sets(d):
    o={}; I={(i['type'],i['id']):i for i in d.get('included',[])}
    for s in d.get('data',[]):
        R=s['relationships'].get('rule_sets',{}).get('data',[])
        o[s['attributes']['scheme_code']]=[(I[('rules_of_origin_rule_set',x['id'])]['attributes']['heading'],I[('rules_of_origin_rule_set',x['id'])]['attributes']['subdivision'],len(I[('rules_of_origin_rule_set',x['id'])]['relationships']['rules']['data'])) for x in R]
    return o
