// One Gregorian calendar; dates are local civil dates represented as UTC midnight.
 S mcISO(int year,int month,int day){if(year<1||year>9999)return "";tm t{};t.tm_year=year-1900;t.tm_mon=month-1;t.tm_mday=day;timegm(&t);if(t.tm_year+1900<1||t.tm_year+1900>9999)return "";return dateIso(t);}
 S mcDay(S s,int delta){tm t{};if(!dateParse(s,t))return "";time_t n=timegm(&t)+86400LL*delta;tm o{};if(!gmtime_r(&n,&o)||o.tm_year+1900<1||o.tm_year+1900>9999)return "";return dateIso(o);}
 S mcDate(S s){tm t{};if(!dateParse(s,t))return "";return s.substr(0,10)+"T00:00:00";}
 int mcYear(S s){return num(s.substr(0,4));}
 int mcMonth(S s){return num(s.substr(5,2));}
 int mcDayNum(S s){return num(s.substr(8,2));}
 S mcShift(S s,int months,bool preserve=false){int y=mcYear(s),m=mcMonth(s);int idx=(y-1)*12+m-1+months;if(idx<0||idx>=9999*12)return "";y=idx/12+1;m=idx%12+1;int last=m==2?28+(y%4==0&&(y%100!=0||y%400==0)):has("4 6 9 11",str(m))?30:31;return mcISO(y,m,preserve?min(last,mcDayNum(s)):1);}
 S mcFirst(C&c){tm t{};dateParse(c.mcBrowse,t);int weekday=t.tm_wday;return mcDay(c.mcBrowse,-((weekday-c.mcFirstDay+7)%7));}
 S mcCell(C&c,int i){tm t{};dateParse(c.mcBrowse,t);return mcDay(c.mcBrowse,i-(t.tm_wday-c.mcFirstDay+7)%7);}
 bool mcAllowed(C&c,S s){return !s.empty()&&(c.dateMin.empty()||s>=c.dateMin)&&(c.dateMax.empty()||s<=c.dateMax);}
 bool mcMonthAllowed(C&c,S s){if(s.empty())return false;S last=mcShift(s,1);last=last.empty()?"9999-12-31T00:00:00":mcDay(last,-1);return (c.dateMin.empty()||last>=c.dateMin)&&(c.dateMax.empty()||s<=c.dateMax);}
 void mcInit(C&c){c.dateValue=mcDate(todayIso());c.mcToday=c.dateValue;c.mcBrowse=c.dateValue.substr(0,7)+"-01T00:00:00";c.mcCursor=c.dateValue;}
 S mcMode(int i){return get({"month","year","decade","century"},i);}
 void mcSetView(D&d,C&c,int mode){if(mode<0||mode>3||mode==c.mcMode)return;int old=c.mcMode;c.mcMode=mode;note(d,c,"VIEWCHANGE",mcMode(mode)+FS+mcMode(old));}
 void mcAsk(D&d,C&c){if(has(c.opts,"DAYSTATE")){S f=mcFirst(c);if(f.empty())f=c.mcBrowse;note(d,c,"GETDAYSTATE",f.substr(0,7)+"-01T00:00:00"+FS+"3");}}
 void mcShow(D&d,C&c,S s,bool ask){if(s.empty())return;S m=s.substr(0,7)+"-01T00:00:00";bool changed=m!=c.mcBrowse;c.mcBrowse=m;c.mcCursor=s;if(changed&&ask)mcAsk(d,c);}
 void mcPick(D&d,C&c,S s,bool user){if(!mcAllowed(c,s))return;c.dateValue=s;mcShow(d,c,s,user);if(user){S e=s+FS+s;note(d,c,"SELCHANGE",e);note(d,c,"SELECT",e);}}
 V mcMonths={"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"};
 S mcTitle(C&c){int y=mcYear(c.mcBrowse),m=mcMonth(c.mcBrowse);if(c.mcMode==0)return mcMonths[m-1]+" "+str(y);if(c.mcMode==1)return str(y);int unit=c.mcMode==2?10:100;return str(y/unit*unit)+"-"+str(y/unit*unit+unit-1);}
 int mcStep(C&c){return c.mcMode==0?c.monthDelta:c.mcMode==1?12:c.mcMode==2?120:1200;}
 void mcGo(D&d,C&c,int dir){S s=mcShift(c.mcBrowse,dir*mcStep(c));if(!s.empty()&&(c.mcMode||mcMonthAllowed(c,s)))mcShow(d,c,s,true);}
 S mcHigherCell(C&c,int i){int y=mcYear(c.mcBrowse);if(c.mcMode==1)return mcISO(y,i+1,1);int unit=c.mcMode==2?1:10,span=unit*10;return mcISO(y/span*span+(i-1)*unit,1,1);}
 struct McCell {Box b;S date,label;int row,col;bool other=false;};
 struct McLayout{Box prev,next,title,footer,body;vector<McCell> cells;bool compact=false;};
 McLayout mcLayout(C&c,int w,int h){
  McLayout l{};int edge=min(3,max(1,w/4));l.prev={0,0,edge,1};l.next={w-edge,0,edge,1};l.title={edge,0,max(0,w-2*edge),1};
  int columns=c.mcMode?4:7,rows=c.mcMode?3:6,top=c.mcMode?1:2,foot=!c.mcMode&&!has(c.opts,"NOTODAY")?1:0;
  l.compact=w<columns*(c.mcMode==3?5:3)||h<top+rows+foot;
  if(l.compact)return l;
  int bodyH=h-top-foot,week=(!c.mcMode&&has(c.opts,"WEEKNUMBERS")&&w>=25)?3:0;l.body={week,top,w-week,bodyH};
  if(foot)l.footer={0,h-1,w,1};
  for(int i=0;i<rows*columns;i++){int r=i/columns,j=i%columns,x=week+j*(w-week)/columns,x2=week+(j+1)*(w-week)/columns,y=top+r*bodyH/rows,y2=top+(r+1)*bodyH/rows;S s=c.mcMode?mcHigherCell(c,i):mcCell(c,i),label;
   if(!s.empty())label=c.mcMode==0?str(mcDayNum(s)):c.mcMode==1?mcMonths[j+4*r]:str(mcYear(s));
   bool other=!s.empty()&&(c.mcMode==0?s.substr(0,7)!=c.mcBrowse.substr(0,7):c.mcMode>1&&(i==0||i==11));
   l.cells.push_back({{x,y,x2-x,y2-y},s,label,r,j,other});
  }return l;
 }
 void mcDraw(C&c,int x,int y,int w,int h,unsigned a){
  auto l=mcLayout(c,w,h);auto draw=[&](Box b,S s,unsigned attr){if(b.w>0&&b.h>0){int pad=max(0,(b.w-(int)s.size())/2);put(y+b.y,x+b.x,b.w,S(b.w,' '),attr);put(y+b.y,x+b.x+pad,b.w-pad,s,attr);}};
  if(l.compact){put(y,x,w,c.dateValue.substr(0,10),a);if(h>1)put(y+1,x,w,mcTitle(c),A_BOLD);return;}
  draw(l.prev,"<",A_BOLD);draw(l.next,">",A_BOLD);draw(l.title,mcTitle(c),A_BOLD|a);
  if(!c.mcMode){V day={"Su","Mo","Tu","We","Th","Fr","Sa"};for(int i=0;i<7;i++){auto b=l.cells[i].b;b.y=1;b.h=1;draw(b,day[(i+c.mcFirstDay)%7],A_BOLD);}
   if(l.body.x)for(int r=0;r<6;r++){auto cell=l.cells[r*7];tm t{};char buf[8]{};if(dateParse(cell.date,t)){strftime(buf,sizeof buf,"%V",&t);put(y+cell.b.y,x,3,buf,A_DIM);}}
  }
  for(auto&cell:l.cells){if(cell.date.empty())continue;unsigned attr=(a&A_DIM)|(cell.other?A_DIM:0);bool selected=c.mcMode==0?cell.date==c.dateValue:c.mcMode==1?cell.date.substr(0,7)==c.dateValue.substr(0,7):c.mcMode==2?mcYear(cell.date)==mcYear(c.dateValue):mcYear(cell.date)/10==mcYear(c.dateValue)/10;
   bool cursor=c.mcMode==0?cell.date==c.mcCursor:c.mcMode==1?cell.date.substr(0,7)==c.mcCursor.substr(0,7):c.mcMode==2?mcYear(cell.date)==mcYear(c.mcCursor):mcYear(cell.date)/10==mcYear(c.mcCursor)/10;
   if(selected||(cursor&&(a&A_REVERSE)))attr|=A_REVERSE;
   if(!c.mcMode){if(!mcAllowed(c,cell.date))attr|=A_DIM;if(cell.date==c.mcToday)attr|=A_UNDERLINE;auto it=c.mcBold.find(cell.date.substr(0,7));if(it!=c.mcBold.end()&&(it->second&(1LL<<(mcDayNum(cell.date)-1))))attr|=A_BOLD;}
   draw(cell.b,cell.label,attr);
  }if(l.footer.w)draw(l.footer,"Today: "+c.mcToday.substr(0,10),A_DIM);
 }
 void mcDown(D&d,C&c,S date){if(date.empty())return;if(c.mcMode){mcShow(d,c,date,true);mcSetView(d,c,c.mcMode-1);}else mcPick(d,c,date,true);}
 bool mcMouse(D&d,C&c,int x,int y,int w,int h){if(c.kind!="MONTHCALENDAR")return false;note(d,c,"RELEASED");auto l=mcLayout(c,w,h);if(l.compact)return true;if(l.prev.hit(x,y))mcGo(d,c,-1);else if(l.next.hit(x,y))mcGo(d,c,1);else if(l.title.hit(x,y))mcSetView(d,c,c.mcMode+1);else if(l.footer.w&&l.footer.hit(x,y))mcPick(d,c,c.mcToday,true);else for(auto&cell:l.cells)if(cell.b.hit(x,y)){mcDown(d,c,cell.date);break;}return true;}
 bool mcKey(D&d,C&c,wint_t k,bool special){if(c.kind!="MONTHCALENDAR")return false;
  if(!special&&(k=='v'||k=='V')){mcSetView(d,c,c.mcMode+1);return true;}
  if((!special&&(k==10||k==13||k==' '))||(special&&k==KEY_ENTER)){mcDown(d,c,c.mcCursor);return true;}
  if(!special)return false;
  if(k==KEY_PPAGE||k==KEY_NPAGE){mcGo(d,c,k==KEY_PPAGE?-1:1);return true;}
  if(k==KEY_HOME){mcShow(d,c,c.mcToday,true);return true;}
  int step=k==KEY_LEFT?-1:k==KEY_RIGHT?1:k==KEY_UP?(c.mcMode?-4:-7):k==KEY_DOWN?(c.mcMode?4:7):0;if(!step)return false;
  if(!c.mcMode){S next=mcDay(c.mcCursor,step);if(mcAllowed(c,next)){mcShow(d,c,next,true);c.dateValue=next;note(d,c,"SELCHANGE",next+FS+next);} }
  else {S next=mcShift(c.mcCursor,step*(c.mcMode==1?1:c.mcMode==2?12:120));if(!next.empty())mcShow(d,c,next,true);}return true;
 }
 S mcRect(Box b){return rect(b.x*8,b.y*16,b.w*8,b.h*16);}
 S mcOp(D&d,C&c,S n,S a,S b){
  if(n=="mc.get")return c.dateValue;
  if(n=="mc.set"){S s=mcDate(a);if(s.empty()||!mcAllowed(c,s))return "0";mcPick(d,c,s,false);return "1";}
  if(n=="mc.view"){if(a.empty())return mcMode(c.mcMode);for(int i=0;i<4;i++)if(a==mcMode(i)){mcSetView(d,c,i);return "1";}return "0";}
  if(n=="mc.today"){if(!a.empty()){S s=mcDate(a);if(s.empty())return "0";c.mcToday=s;}return c.mcToday;}
  if(n=="mc.range"){S low=mcDate(a),high=mcDate(b);if((!a.empty()&&low.empty())||(!b.empty()&&high.empty())||(!low.empty()&&!high.empty()&&low>high))return "0";c.dateMin=low;c.dateMax=high;if(!low.empty()&&c.dateValue<low)mcPick(d,c,low,false);else if(!high.empty()&&c.dateValue>high)mcPick(d,c,high,false);return "1";}
  if(n=="mc.getRange")return c.dateMin+FS+c.dateMax;
  if(n=="mc.months"){S f=a=="P"?mcCell(c,0):c.mcBrowse,l=a=="P"?mcCell(c,41):mcShift(c.mcBrowse,1);if(a!="P")l=l.empty()?"9999-12-31T00:00:00":mcDay(l,-1);if(f.empty())f="0001-01-01T00:00:00";if(l.empty())l="9999-12-31T00:00:00";return f+FS+l+FS+str((mcYear(l)-mcYear(f))*12+mcMonth(l)-mcMonth(f)+1);}
  if(n=="mc.firstDay"){if(!a.empty()&&num(a)>=0&&num(a)<=6)c.mcFirstDay=(num(a)+1)%7;return str((c.mcFirstDay+6)%7);}
  if(n=="mc.dayState"||n=="mc.dayStateFrom"){S f=n=="mc.dayState"?mcFirst(c):mcDate(a);if(f.empty())f=c.mcBrowse;for(auto &v:split(n=="mc.dayState"?a:b,' '))if(!v.empty()&&!f.empty()){c.mcBold[f.substr(0,7)]=num(v)&0xffffffffLL;f=mcShift(f,1);}return "1";}
  if(n=="mc.minRect")return str((has(c.opts,"WEEKNUMBERS")?25:21)*8)+" "+str((has(c.opts,"NOTODAY")?8:9)*16);
  auto area=controlBox(d,c,layout(d));auto l=mcLayout(c,area.w,area.h);
  if(n=="mc.hit"){int x=num(a)/8,y=num(b)/16;if(num(a)<0||num(b)<0||x>=area.w||y>=area.h||l.compact)return "NOWHERE";if(l.prev.hit(x,y))return "PREV";if(l.next.hit(x,y))return "NEXT";if(l.title.hit(x,y))return "TITLE";if(l.footer.w&&l.footer.hit(x,y))return "TODAY";if(!c.mcMode)for(auto&cell:l.cells)if(cell.b.hit(x,y)&&!cell.date.empty())return "DATE "+cell.date;return "NOWHERE";}
  if(n=="mc.grid"&&!l.compact&&!c.mcMode){Box box{};S f,t,name;bool sel=false;int row=num(get(split(b,' '),0)),col=num(get(split(b,' '),1));if(a=="NEXT")box=l.next;else if(a=="PREV")box=l.prev;else if(a=="FOOTER")box=l.footer;else if(a=="HEADER"){box={0,0,area.w,1};name=mcTitle(c);f=c.mcBrowse;t=mcDay(mcShift(f,1),-1);}else if(a=="CALENDAR"){box={0,0,area.w,area.h};name=mcTitle(c);f=c.mcBrowse;t=mcDay(mcShift(f,1),-1);}else if(a=="CONTROL"||a=="BODY"){box=a=="CONTROL"?Box{0,0,area.w,area.h}:l.body;f=l.cells.front().date;t=l.cells.back().date;}else if(a=="ROW"&&row>=0&&row<6){auto &u=l.cells[row*7];auto &v=l.cells[row*7+6];box={u.b.x,u.b.y,v.b.x+v.b.w-u.b.x,u.b.h};f=u.date;t=v.date;}else if(a=="CELL"&&row>=0&&row<6&&col>=0&&col<7){auto &u=l.cells[row*7+col];box=u.b;f=t=u.date;name=u.label;sel=f==c.dateValue;}if(box.w<=0||box.h<=0)return "";if(!f.empty()&&t.empty())t="9999-12-31T00:00:00";return mcRect(box)+FS+f+FS+t+FS+name+FS+str(sel);}
  return "";
 }
