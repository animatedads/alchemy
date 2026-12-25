// DateTimePicker calendar uses the MonthCalendar layout without creating a public
// child control. Browsing is provisional; the original time survives selection.
 bool dtpCanDrop(C&c){return c.kind=="DATETIMEPICKER"&&!has(c.opts,"UPDOWN")&&!has(c.opts,"TIME");}
 C* dtpActive(D&d){for(auto&c:d.controls)if(c.dateOpen&&visible(d,c)&&c.enabled)return &c;return nullptr;}
 Box dtpBox(D&d,C&c){auto field=controlBox(d,c,layout(d));int w=30,h=11;
  if(cols()<w||rows()-1<h||field.w<=0||field.h<=0)return {};
  int x=has(c.opts,"RIGHT")?field.x+field.w-w:field.x;
  int below=rows()-1-field.y-field.h,above=field.y;
  int y=below>=h?field.y+field.h:above>=h?field.y-h:bound(field.y+field.h,0,rows()-1-h);
  return {bound(x,0,cols()-w),y,w,h};
 }
 void dtpClose(D&d,C&c){if(!c.dateOpen)return;c.dateOpen=false;note(d,c,"CLOSEUP");dirty=true;}
 bool dtpOpen(D&d,C&c){if(c.dateOpen)return true;if(!dtpCanDrop(c)||!visible(d,c)||!c.enabled)return false;
  focus(d,&c-d.controls.data());if(!dtpBox(d,c).h)return false;
  if(auto p=dtpActive(d))dtpClose(d,*p);
  c.dateOpen=true;c.mcCursor=mcDate(c.dateValue);c.mcBrowse=c.mcCursor.substr(0,7)+"-01T00:00:00";note(d,c,"DROPDOWN");dirty=true;return true;
 }
 C dtpCalendar(C&c){C q;q.kind="MONTHCALENDAR";q.mcBrowse=c.mcBrowse;q.mcCursor=c.mcCursor;q.dateValue=c.mcCursor;q.mcToday=mcDate(todayIso());q.dateMin=mcDate(c.dateMin);q.dateMax=mcDate(c.dateMax);return q;}
 void dtpBrowse(C&c,S s){if(s.empty())return;c.mcCursor=mcDate(clampDate(c,s));c.mcBrowse=c.mcCursor.substr(0,7)+"-01T00:00:00";}
 void dtpPick(D&d,C&c,S s){auto q=dtpCalendar(c);if(!mcAllowed(q,s))return;dtpClose(d,c);dateOp(d,c,"dtp.setUser",s.substr(0,10)+c.dateValue.substr(10),"");}
 void dtpDraw(D&d,C&c){auto b=dtpBox(d,c);if(!b.h)return;auto q=dtpCalendar(c);controlPaint(d,c);for(int y=0;y<b.h;y++)put(b.y+y,b.x,b.w,S(b.w,' '));frame(b.y,b.x,b.w,b.h,"");mcDraw(q,b.x+1,b.y+1,b.w-2,b.h-2,A_REVERSE);}
 bool dtpPopupKey(D&d,C&c,wint_t k,bool special){
  if((!special&&k==27)||(special&&k==KEY_F(4))){dtpClose(d,c);return true;}
  if((!special&&k==9)||(special&&k==KEY_BTAB)){dtpClose(d,c);tab(d,special?-1:1);return true;}
  if((!special&&(k==10||k==13||k==' '))||(special&&k==KEY_ENTER)){dtpPick(d,c,c.mcCursor);return true;}
  if(special){if(k==KEY_PPAGE||k==KEY_NPAGE)dtpBrowse(c,mcShift(c.mcCursor,k==KEY_PPAGE?-1:1,true));else if(k==KEY_HOME)dtpBrowse(c,mcDate(todayIso()));else {int n=k==KEY_LEFT?-1:k==KEY_RIGHT?1:k==KEY_UP?-7:k==KEY_DOWN?7:0;if(n)dtpBrowse(c,mcDay(c.mcCursor,n));}}
  return true;
 }
 bool dtpPopupMouse(D&d,int x,int y,bool left){auto c=dtpActive(d);if(!c||!left)return false;auto b=dtpBox(d,*c);if(b.hit(x,y)){
  auto q=dtpCalendar(*c);auto l=mcLayout(q,b.w-2,b.h-2);x-=b.x+1;y-=b.y+1;
  if(l.prev.hit(x,y)||l.next.hit(x,y))dtpBrowse(*c,mcShift(c->mcCursor,l.prev.hit(x,y)?-1:1,true));
  else if(l.footer.hit(x,y))dtpPick(d,*c,q.mcToday);
  else for(auto&cell:l.cells)if(cell.b.hit(x,y)){dtpPick(d,*c,cell.date);break;}
  return true;
 }auto f=controlBox(d,*c,layout(d));dtpClose(d,*c);return f.hit(x,y);}
 void dtpToggle(D&d,C&c){if(!has(c.opts,"SHOWNONE"))return;c.dateValid=!c.dateValid;note(d,c,"DATETIMECHANGE",c.dateValue+FS+str(c.dateValid));}
