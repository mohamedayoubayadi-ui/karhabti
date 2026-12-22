"""Port Python fidèle de rules_engine.dart, pour vérifier la logique
(Dart n'est pas installé ici). Mêmes scénarios que test/rules_engine_test.dart."""
from datetime import date, datetime, timedelta
import calendar, math

JPM = 30.4375
def jours(a,b): return (b-a).days
def ajouter_mois(d,m):
    t=d.month-1+m; y=d.year+t//12; mo=t%12+1
    return date(y,mo,min(d.day,calendar.monthrange(y,mo)[1]))
def rnd(x): return math.floor(x+0.5)   # Dart round(): half away from zero (x>0)

class V:
    def __init__(s,km=50000,pj=40,d=date(2026,6,1)): s.km,s.pj,s.d=km,pj,d
def km_estime(v,now):
    j=jours(v.d,now); return v.km if j<=0 else v.km+rnd(v.pj*j)
def echeance(v,op,dern,now):
    if dern is None: return dict(statut='inconnu')
    fk=ft=None; kr=jr=None
    if op.get('km'):
        ek=dern['km']+op['km']; kr=ek-km_estime(v,now); fk=kr/op['km']
    if op.get('mois'):
        ed=ajouter_mois(dern['date'],op['mois']); jr=jours(now,ed); ft=jr/(op['mois']*JPM)
    u=min(x for x in (fk,ft) if x is not None)
    st='enRetard' if u<=0 else 'bientot' if u<0.10 else 'ok'
    return dict(statut=st,kr=kr,jr=jr,ek=(dern['km']+op['km']) if op.get('km') else None,
                ed=ajouter_mois(dern['date'],op['mois']) if op.get('mois') else None)
def rappel(e,v,now,lead=7):
    if e['statut']=='inconnu': return None
    today=datetime(now.year,now.month,now.day); c=[]
    if e['ed']: c.append(datetime(e['ed'].year,e['ed'].month,e['ed'].day))
    if e['kr'] is not None and v.pj>0: c.append(today+timedelta(days=math.floor(e['kr']/v.pj)))
    due=min(c); r=datetime(due.year,due.month,due.day,9)-timedelta(days=lead)
    if not r>datetime(now.year,now.month,now.day,0,0):
        if e['statut']=='ok': return None
        r=datetime(now.year,now.month,now.day,9)+timedelta(days=1)
    return r

now=date(2026,6,1); vid=dict(km=10000,mois=12)
ok=0
def check(n,c):
    global ok; assert c,n; ok+=1; print('OK ',n)
check('km estimé', km_estime(V(d=date(2026,5,22)),now)==50400)
check('inconnu', echeance(V(),vid,None,now)['statut']=='inconnu')
e=echeance(V(),vid,dict(date=date(2026,5,1),km=48000),now)
check('ok',e['statut']=='ok' and e['ek']==58000 and e['kr']==8000)
e=echeance(V(),vid,dict(date=date(2026,5,1),km=40500),now)
check('bientôt',e['kr']==500 and e['statut']=='bientot')
e=echeance(V(),vid,dict(date=date(2026,5,1),km=38000),now)
check('en retard km',e['kr']==-2000 and e['statut']=='enRetard')
e=echeance(V(),vid,dict(date=date(2025,5,1),km=49000),now)
check('temps décide',e['kr']==9000 and e['statut']=='enRetard' and e['jr']==-31)
check('fin de mois',ajouter_mois(date(2026,1,31),1)==date(2026,2,28) and ajouter_mois(date(2026,11,15),3)==date(2027,2,15))
air=dict(km=20000)
e2=echeance(V(),air,dict(date=date(2024,1,1),km=29000),now)
check('tri: air en retard',e2['statut']=='enRetard')
def nouveau(anc,akm,ad,nkm,nd):
    j=jours(ad,nd)
    if j<7 or nkm<=akm: return anc
    return .5*anc+.5*((nkm-akm)/j)
check('rythme lissé',nouveau(40,50000,date(2026,5,1),50600,date(2026,5,21))==35)
check('rythme peu fiable',nouveau(40,50000,date(2026,5,1),50900,date(2026,5,3))==40)
e=echeance(V(),vid,dict(date=date(2025,7,1),km=45000),now)
check('rappel 24 juin 9h',rappel(e,V(),now)==datetime(2026,6,24,9))
check('pas de rappel inconnu',rappel(echeance(V(),vid,None,now),V(),now) is None)
print(ok,'vérifications réussies')
