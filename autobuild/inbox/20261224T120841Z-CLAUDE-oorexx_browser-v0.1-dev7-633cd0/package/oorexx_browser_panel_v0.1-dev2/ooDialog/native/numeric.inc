// Numeric controls. ScrollBar position is owned by the Rexx application.
 S todayIso(){time_t now=time(nullptr);tm t{};localtime_r(&now,&t);char b[32];strftime(b,sizeof b,"%Y-%m-%dT%H:%M:%S",&t);return b;}
 bool dateParse(const S&s,tm&t){if(s.size()!=10&&s.size()!=19)return false;for(size_t i=0;i<s.size();i++){char expected=i==4||i==7?'-':i==10?'T':i==13||i==16?':':0;if(expected?s[i]!=expected:(s[i]<'0'||s[i]>'9'))return false;}int y,m,d,hh=0,mm=0,ss=0;char extra;int n=sscanf(s.c_str(),"%4d-%2d-%2dT%2d:%2d:%2d%c",&y,&m,&d,&hh,&mm,&ss,&extra);if(n!=(s.size()==10?3:6)||y<1||y>9999||m<1||m>12||d<1||d>31||hh<0||hh>23||mm<0||mm>59||ss<0||ss>59)return false;t={};t.tm_year=y-1900;t.tm_mon=m-1;t.tm_mday=d;t.tm_hour=hh;t.tm_min=mm;t.tm_sec=ss;tm original=t;time_t v=timegm(&t);tm check{};if(!gmtime_r(&v,&check)||check.tm_year!=original.tm_year||check.tm_mon!=original.tm_mon||check.tm_mday!=original.tm_mday)return false;return true;}
 S dateIso(tm t){char b[80];snprintf(b,sizeof b,"%04d-%02d-%02dT%02d:%02d:%02d",t.tm_year+1900,t.tm_mon+1,t.tm_mday,t.tm_hour,t.tm_min,t.tm_sec);return b;}
 S clampDate(C&c,S v){S day=v.substr(0,10);if(!c.dateMin.empty()&&day<c.dateMin)return c.dateMin+"T00:00:00";if(!c.dateMax.empty()&&day>c.dateMax)return c.dateMax+"T23:59:59";return v;}
 S dateOp(D&d,C&c,S n,S a,S b){
  if(n=="dtp.get")return c.dateValue;
  if(n=="dtp.valid")return str(c.dateValid);
  if(n=="dtp.getRange")return c.dateMin+FS+c.dateMax;
  if(n=="dtp.range"){tm t{};if((!a.empty()&&(a.size()!=10||!dateParse(a,t)))||(!b.empty()&&(b.size()!=10||!dateParse(b,t)))||(!a.empty()&&!b.empty()&&a>b))return "0";c.dateMin=a;c.dateMax=b;c.dateValue=clampDate(c,c.dateValue);if(c.dateOpen)dtpBrowse(c,c.mcCursor);return "1";}
  if(n=="dtp.set"||n=="dtp.setUser"){if(a=="NONE"&&n=="dtp.setUser"&&has(c.opts,"SHOWNONE")){c.dateValid=false;note(d,c,"DATETIMECHANGE",c.dateValue+FS+"0");return "1";}tm t{};if(a.size()!=19||!dateParse(a,t))return "0";S old=c.dateValue;bool valid=c.dateValid;c.dateValue=clampDate(c,dateIso(t));c.dateValid=true;if(c.dateOpen)dtpBrowse(c,c.dateValue);if(n=="dtp.setUser"&&(old!=c.dateValue||!valid))note(d,c,"DATETIMECHANGE",c.dateValue+FS+"1");return "1";}
  if(n=="dtp.none"){if(has(c.opts,"SHOWNONE"))c.dateValid=false;return "1";}
  if(n=="dtp.close"){dtpClose(d,c);return "1";}
  return "";
 }
 void dateStep(D&d,C&c,int days){tm t{};if(!dateParse(c.dateValue,t))return;time_t v=timegm(&t);v+=days*86400LL;tm out{};if(!gmtime_r(&v,&out)||out.tm_year+1900<1||out.tm_year+1900>9999)return;S next=clampDate(c,dateIso(out));if(next!=c.dateValue||!c.dateValid){c.dateValue=next;c.dateValid=true;note(d,c,"DATETIMECHANGE",next+FS+"1");}}
 void udSet(D&d,C&c,N value){c.pos=bound(value,c.low,c.high);auto b=ctl(d,c.buddy);if(b&&b->kind=="EDIT"&&(has(c.opts,"BUDDYINT")||has(c.opts,"SETBUDDYINT"))){b->text=str(c.pos);b->caret=b->anchor=b->text.size();cmd(d,*b,0x400);cmd(d,*b,0x300);}}
 void udStep(D&d,C&c,int direction){N v=(N)c.pos+(N)direction*c.udIncrement;if(has(c.opts,"WRAP")){if(v>c.high)v=c.low;if(v<c.low)v=c.high;}int n=bound(v,c.low,c.high);note(d,c,"DELTAPOS",str(c.pos)+FS+str((N)n-c.pos));udSet(d,c,n);}
 void sbSend(D&d,C&c,int code,N position=0){event(d,"SB",c.id,str(code),str(position));event(d,"SB",c.id,"8","0");}
 bool numericKey(D&d,C&c,wint_t k,bool special){
  if(c.kind=="DATETIMEPICKER"){if(special&&k==KEY_F(4)){dtpOpen(d,c);return true;}if(!special&&k==' '&&has(c.opts,"SHOWNONE")){dtpToggle(d,c);return true;}}
  if(!special)return false;
  if(c.kind=="EDIT"&&(k==KEY_UP||k==KEY_DOWN)){for(auto &q:d.controls)if(q.kind=="UPDOWN"&&q.buddy==c.id&&q.enabled&&q.visible&&has(q.opts,"ARROWKEYS")){udStep(d,q,k==KEY_UP?1:-1);return true;}}
  if(c.kind=="UPDOWN"&&(k==KEY_UP||k==KEY_DOWN||k==KEY_LEFT||k==KEY_RIGHT)){udStep(d,c,k==KEY_UP||k==KEY_RIGHT?1:-1);return true;}
  if(c.kind=="DATETIMEPICKER"&&(k==KEY_UP||k==KEY_DOWN||k==KEY_LEFT||k==KEY_RIGHT||k==KEY_PPAGE||k==KEY_NPAGE)){dateStep(d,c,k==KEY_UP||k==KEY_RIGHT?1:k==KEY_PPAGE?7:k==KEY_NPAGE?-7:-1);return true;}
  if(c.kind=="SCROLLBAR"){
   int code=k==KEY_UP||k==KEY_LEFT?0:k==KEY_DOWN||k==KEY_RIGHT?1:k==KEY_PPAGE?2:k==KEY_NPAGE?3:k==KEY_HOME?6:k==KEY_END?7:-1;if(code>=0){sbSend(d,c,code);return true;}
  }return false;
 }
 void drawNumeric(C&c,int x,int y,int w,int h,unsigned a){
  if(c.kind=="UPDOWN"){if(h>=2){put(y,x,w,"^",a);put(y+h-1,x,w,"v",a);}else put(y,x,w,"^v",a);return;}
  if(c.kind=="DATETIMEPICKER"){int arrow=dtpCanDrop(c)&&w>=4?3:0;S val=c.dateValid?(has(c.opts,"TIME")?c.dateValue.substr(11):c.dateValue.substr(0,10)):"[none]";if(has(c.opts,"SHOWNONE"))val=(c.dateValid?"[x] ":"[ ] ")+val;put(y,x,w,S(w,' '),a);put(y,x,w-arrow,val,a);if(arrow)put(y,x+w-arrow,arrow,"[v]",a|A_BOLD);return;}
  bool vertical=has(c.opts,"VERTICAL");int len=vertical?h:w;int track=max(1,len-2);int thumb=bound(((N)c.pos-c.low)*(track-1)/max(1LL,(N)c.high-c.low),0,track-1);
  for(int i=0;i<len;i++){S t=i==0?(vertical?"^":"<"):i==len-1?(vertical?"v":">"):i-1==thumb?"#":vertical?"|":"-";put(y+(vertical?i:0),x+(vertical?0:i),vertical?w:1,t,a);}
 }
 bool numericMouse(D&d,C&c,int x,int y,int w,int h){
  if(c.kind=="DATETIMEPICKER"){if(has(c.opts,"SHOWNONE")&&x<3)dtpToggle(d,c);else if(dtpCanDrop(c))dtpOpen(d,c);return true;}
  if(c.kind=="UPDOWN"){udStep(d,c,h>=2?(y<h/2?1:-1):(x<w/2?1:-1));return true;}
  if(c.kind=="SCROLLBAR"){bool ver=has(c.opts,"VERTICAL");int p=ver?y:x,len=ver?h:w;if(p==0)sbSend(d,c,0);else if(p==len-1)sbSend(d,c,1);else {N pos=(N)c.low+((N)c.high-c.low)*(p-1)/max(1,len-3);sbSend(d,c,4,pos);}return true;}
  return false;
 }
