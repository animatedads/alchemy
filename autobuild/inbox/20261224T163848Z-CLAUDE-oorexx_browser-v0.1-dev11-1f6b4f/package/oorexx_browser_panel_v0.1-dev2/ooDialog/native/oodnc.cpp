// ooDialog terminal renderer. Architecture: Tom Dyer. CPL v1.0.
#include <oorexxapi.h>
#include <oorexxerrors.h>
#include "curses_abi.h"
#include <algorithm>
#include <chrono>
#include <clocale>
#include <climits>
#include <cctype>
#include <condition_variable>
#include <cwchar>
#include <ctime>
#include <sstream>
#include <deque>
#include <future>
#include <map>
#include <mutex>
#include <set>
#include <string>
#include <thread>
#include <vector>
#include <unistd.h>
#include <sys/ioctl.h>
#include <stdexcept>
using namespace std;
using namespace std::chrono_literals;
using S=string; using V=vector<S>; using N=long long;
constexpr char FS=31, RS=30;
V split(S s,char sep){V v;size_t i=0,j;while((j=s.find(sep,i))!=S::npos){v.push_back(s.substr(i,j-i));i=j+1;}v.push_back(s.substr(i));return v;}
S get(const V &v,size_t i){return i<v.size()?v[i]:"";}
N num(const S&s){try{return stoll(s);}catch(...){return 0;}}
int bound(N n,int lo,int hi){return (int)clamp(n,(N)lo,(N)hi);}
S str(N x){return to_string(x);}
S upper(S s){for(char &c:s)if(c>='a'&&c<='z')c-=32;return s;}
bool has(const S&s,const S&w){return (" "+s+" ").find(" "+w+" ")!=S::npos;}
map<S,S> rec(S s){map<S,S> m;for(auto a:split(s,FS)){auto p=a.find('=');if(p!=S::npos)m[a.substr(0,p)]=a.substr(p+1);}return m;}
S rect(int x,int y,int w,int h){return str(x)+" "+str(y)+" "+str(x+w)+" "+str(y+h);}
struct LVColumn {S text,fmt;int width=0;};
struct LVRow {V cells;N uid=0;bool sel=false,checked=false;};
struct TVNode {S text;N parent=0;vector<N> kids;bool open=false,bold=false;};
struct StatusPart {int edge=-1;S text,tip,icon;};
struct ToolButton {N cmd;S text;set<S> style,state;N image;};
struct Band {int id=0,child=0,cx=0;S text,fg,bg;set<S> style;};
struct C {int id=0,x=0,y=0,w=8,h=16,group=0;S kind,text,opts,cue,fg,bg,progressColor,undoText;bool canUndo=false,typing=false,unicode=true;size_t undoCaret=0,undoAnchor=0;int editTop=0,editLeft=0,marginLeft=0,marginRight=0,extent=0,hover=-1,indent=19,ccVersion=6,monthDelta=1,tickFreq=0;N mcFont=0;set<int> ticks;unsigned fontAttr=0;bool fontSet=false;bool visible=true,enabled=true,tab=true,read=false,pass=false,modified=false;int check=0,sel=-1,top=0,low=0,high=100,pos=0,step=10,line=1,page=-1,limit=100000;size_t caret=0,anchor=0;V items;vector<N> itemIds;bool comboOpen=false;int comboChoice=0;set<int> selected;vector<LVColumn> columns;vector<LVRow> records;N uid=0,treeSel=0;int column=0,buddy=0,udIncrement=1;vector<StatusPart> parts{{}};vector<ToolButton> buttons;vector<Band> bands;S barFg;int barSel=-1,barHeight=16;bool simple=false;S simpleText,barColor;S dateValue,dateMin,dateMax,mcToday,mcBrowse,mcCursor;int mcMode=0,mcFirstDay=0;map<S,N> mcBold;bool dateValid=true,dateOpen=false;set<S> extended;S view="REPORT";map<N,TVNode> nodes;vector<N> roots;};
struct MenuItem {int id=0;S text,flags;vector<MenuItem> kids;};
struct D {S key,title,fg,bg;unsigned fontAttr=0;int w=320,h=160,x=0,y=0,def=1,focus=-1,group=0,scroll=0;bool shown=false,enabled=true,close=true,box=false;S token;vector<C> controls;set<S> subs;vector<MenuItem> menu;};
struct Engine {
 S clipboard;map<S,D> ds; V order; SCREEN* screen=nullptr; bool dirty=false;bool menuActive=false,menuPopup=false;S menuOwner,menuToken;int menuTop=-1,menuX=0,menuY=0;vector<vector<MenuItem>> menuStack;vector<int> menuChoice;
 mutex m; condition_variable cv,evcv; deque<packaged_task<S()>> jobs; deque<S> events; thread worker; bool stopping=false;
 Engine(){worker=thread([this]{loop();});}
 ~Engine(){stop();}
 void stop(){ {lock_guard<mutex> l(m);stopping=true;}cv.notify_all();evcv.notify_all();if(worker.joinable())worker.join();}
 S call(S name,S payload){packaged_task<S()> j([this,name,payload]{return command(name,payload);});auto f=j.get_future();{lock_guard<mutex> l(m);if(stopping)throw runtime_error("renderer stopped");jobs.push_back(move(j));}cv.notify_one();return f.get();}
 S next(int ms){unique_lock<mutex> l(m);evcv.wait_for(l,chrono::milliseconds(max(0,ms)),[&]{return stopping||!events.empty();});if(events.empty())return "";S r=move(events.front());events.pop_front();return r;}
 void event(D&d,S kind,int id,S code,S extra=""){S s=d.key+FS+kind+FS+str(id)+FS+code+FS+extra;{lock_guard<mutex> l(m);events.push_back(s);}evcv.notify_one();}
 bool sub(D&d,int id,S code){return d.subs.count(str(id)+"."+code)||d.subs.count(str(id)+".*")||d.subs.count("*."+code)||d.subs.count("*.*");}
 void cmd(D&d,C&c,int code,bool always=false){if(always||sub(d,c.id,str(code)))event(d,"CMD",c.id,str(code));}
 void note(D&d,C&c,S code,S extra=""){if(sub(d,c.id,code))event(d,"NOTIFY",c.id,code,extra);}
 void open(){if(screen)return;if(!isatty(0)||!isatty(1))throw runtime_error("ooDialog ncurses needs a terminal on stdin and stdout");setlocale(LC_CTYPE,"");screen=newterm(nullptr,stdout,stdin);if(!screen)throw runtime_error("ncurses newterm failed (check TERM)");colourStart();cbreak();noecho();keypad(stdscr,true);wtimeout(stdscr,0);mousemask(ALL_MOUSE_EVENTS|REPORT_MOUSE_POSITION,nullptr);mouseinterval(0);curs_set(0);dirty=true;}
 void close(){if(screen){mousemask(0,nullptr);endwin();delscreen(screen);screen=nullptr;colourReset();}}
 D* active(){for(auto i=order.rbegin();i!=order.rend();++i){auto f=ds.find(*i);if(f!=ds.end()&&f->second.shown)return &f->second;}return nullptr;}
 C* ctl(D&d,int id){for(auto &c:d.controls)if(c.id==id)return &c;return nullptr;}
 C* focused(D&d){return d.focus>=0&&d.focus<(int)d.controls.size()?&d.controls[d.focus]:nullptr;}
 bool focusable(D&d,C&c){return visible(d,c)&&c.enabled&&c.tab&&has("BUTTON CHECK RADIO EDIT LIST COMBO TRACKBAR TAB LISTVIEW TREEVIEW UPDOWN SCROLLBAR DATETIMEPICKER MONTHCALENDAR TOOLBAR",c.kind);}
 void focus(D&d,int idx,bool reveal=true){if(idx==d.focus){if(reveal)revealFocus(d);return;}auto old=focused(d);if(old){if(old->kind=="COMBO"){comboClose(d,*old,false);cmd(d,*old,4);}if(old->kind=="DATETIMEPICKER"){dtpClose(d,*old);note(d,*old,"NM_KILLFOCUS");}if(old->kind=="LIST")cmd(d,*old,5);endTyping(*old);if(old->kind=="EDIT")cmd(d,*old,0x200);if(old->kind=="BUTTON")cmd(d,*old,7);}d.focus=idx;auto c=focused(d);if(c){if(c->kind=="COMBO")cmd(d,*c,3);if(c->kind=="DATETIMEPICKER")note(d,*c,"NM_SETFOCUS");if(c->kind=="LIST")cmd(d,*c,4);if(c->kind=="EDIT")cmd(d,*c,0x100);if(c->kind=="BUTTON")cmd(d,*c,6);}if(reveal)revealFocus(d);dirty=true;}
 void tab(D&d,int dir){int n=d.controls.size();if(!n)return;int i=d.focus;for(int k=0;k<n;k++){i=(i+dir+n)%n;if(focusable(d,d.controls[i])){focus(d,i);return;}}focus(d,-1);}
 void raise(D&d){order.erase(remove(order.begin(),order.end(),d.key),order.end());order.push_back(d.key);}
 void add(D&d,map<S,S> a){C c;c.id=num(a["id"]);c.kind=upper(a["kind"]);c.text=a["text"];c.opts=upper(a["opts"]);c.x=bound(num(a["x"])*2,-10000,10000);c.y=bound(num(a["y"])*2,-10000,10000);c.w=bound(num(a["cx"])*2,1,10000);c.h=bound(num(a["cy"])*2,1,10000);c.enabled=!has(c.opts,"DISABLED");c.visible=!has(c.opts,"HIDDEN");c.tab=!has(c.opts,"NOTAB");c.read=has(c.opts,"READONLY");c.pass=has(c.opts,"PASSWORD");c.caret=c.anchor=c.text.size();if(has(c.opts,"GROUP"))d.group++;c.group=d.group;if(has(c.opts,"DEFAULT"))d.def=c.id;if(c.kind=="UPDOWN"&&has(c.opts,"AUTOBUDDY")&&!d.controls.empty())c.buddy=d.controls.back().id;if(c.kind=="DATETIMEPICKER")c.dateValue=todayIso();if(c.kind=="MONTHCALENDAR")mcInit(c);d.controls.push_back(move(c));dirty=true;}
 int cols(){if(screen)return getmaxx(stdscr);winsize ws{};return ioctl(1,TIOCGWINSZ,&ws)==0&&ws.ws_col?ws.ws_col:80;}
 int rows(){if(screen)return getmaxy(stdscr);winsize ws{};return ioctl(1,TIOCGWINSZ,&ws)==0&&ws.ws_row?ws.ws_row:24;}
 // virtual pixels: 8 x 16 per terminal cell, scaled down to available space only when necessary.
 struct Layout{int x,y,w,h;double sx,sy;int contentH,offset;};
 Layout layout(D&d){int W=max(1,cols()-2),extra=d.menu.empty()?0:1,H=max(1,rows()-3-extra);int natural=max(3,(d.h+15)/16),w=min(W,max(12,(d.w+7)/8)),h=min(H,natural);
  // Mild compression retains existing compact layouts. Larger forms use a viewport
  // at full natural row density, so adjacent controls never collapse onto one row.
  int contentH=natural*2>h*3?natural:h;d.scroll=bound(d.scroll,0,contentH-h);
  return {max(0,(cols()-w-2)/2),max(0,(rows()-h-2-extra)/2),w,h,(double)w/d.w,(double)contentH/d.h,contentH,d.scroll};}
 int clipTop=-1,clipBottom=INT_MAX;
 void revealFocus(D&d){auto l=layout(d);auto c=focused(d);if(!c||l.contentH==l.h)return;auto b=controlBox(d,*c,l);if(b.h<=0)return;
  int top=l.y+1+(d.menu.empty()?0:1),bottom=top+l.h;
  if(b.y<top||b.h>l.h)d.scroll+=b.y-top;
  else if(b.y+b.h>bottom)d.scroll+=b.y+b.h-bottom;
  d.scroll=bound(d.scroll,0,l.contentH-l.h);dirty=true;
 }
 void pageDialog(D&d,int dir){auto l=layout(d);if(l.contentH==l.h)return;
  if(auto c=comboActive(d))comboClose(d,*c,false);
  if(auto c=dtpActive(d))dtpClose(d,*c);
  d.scroll=bound((N)d.scroll+dir*max(1,l.h-2),0,l.contentH-l.h);dirty=true;
 }
 void put(int y,int x,int width,S s,unsigned attr=0){
  if(y<clipTop||y>=clipBottom||y<0||y>=rows()||x<0||x>=cols()||width<=0)return;
  width=min(width,cols()-x);wstring ws;mbstate_t st{};size_t i=0;int cells=0;
  while(i<s.size()&&cells<width){wchar_t wc;size_t z=mbrtowc(&wc,s.data()+i,s.size()-i,&st);if(z==(size_t)-1||z==(size_t)-2||z==0){wc=L'?';z=1;st={};}i+=z;if(wc<32||wc==127)wc=L' ';int cw=wcwidth(wc);if(cw<0){wc=L'?';cw=1;}if(cells+cw>width)break;ws+=wc;cells+=cw;}
  wattr_set(stdscr,attr|paintFont,colourPair(),nullptr);
  wmove(stdscr,y,x);waddnwstr(stdscr,ws.c_str(),ws.size());
  wattr_set(stdscr,0,0,nullptr);
 }
 void frame(int y,int x,int w,int h,S title){if(w<2||h<2)return;put(y,x,w,"+"+S(w-2,'-')+"+");for(int j=1;j<h-1;j++){put(y+j,x,1,"|");put(y+j,x+w-1,1,"|");}put(y+h-1,x,w,"+"+S(w-2,'-')+"+");if(!title.empty())put(y,x+2,w-4," "+title+" ",A_BOLD);}
 S label(S s){S t;for(size_t i=0;i<s.size();++i){if(s[i]=='&'&&i+1<s.size()){if(s[i+1]=='&'){t+='&';++i;}continue;}t+=s[i];}return t;}
#include "views.inc"
#include "bars.inc"
#include "rebar.inc"
#include "colour.inc"
#include "interaction.inc"
#include "numeric.inc"
#include "calendar.inc"
#include "datepicker.inc"
#include "messages.inc"
#include "input.inc"
#include "combo.inc"
#include "list.inc"
 void render(){if(!screen)return;paintFg=paintBg=-1;paintFont=0;werase(stdscr);D*d=active();if(!d){if(menuActive)drawMenu();wrefresh(stdscr);return;}auto l=layout(*d);int extra=d->menu.empty()?0:1;basePaint(*d);if(paintBg>=0)for(int row=0;row<l.h+2+extra;++row)put(l.y+row,l.x,l.w+2,S(l.w+2,' '));frame(l.y,l.x,l.w+2,l.h+2+extra,d->title);if(extra)drawMenuBar(*d,l);
 if(rows()<6||cols()<20){put(0,0,cols(),"Terminal too small");wrefresh(stdscr);return;}
 clipTop=l.y+1+extra;clipBottom=clipTop+l.h;
 int cursorX=-1,cursorY=-1;for(size_t i=0;i<d->controls.size();++i){C&c=d->controls[i];if(!visible(*d,c))continue;auto b=controlBox(*d,c,l);int x=b.x,y=b.y,w=b.w,h=b.h;if(w<=0||h<=0||y>=clipBottom||y+h<=clipTop)continue;controlPaint(*d,c);if(!c.bg.empty()||((c.kind=="STATUSBAR"||c.kind=="REBAR")&&!c.barColor.empty()))for(int j=0;j<h;++j)put(y+j,x,w,S(w,' '));unsigned a=!c.enabled?A_DIM:(int)i==d->focus?A_REVERSE:0;S t=label(c.text);
  if(c.kind=="REBAR")drawRebar(c,l,x,y,w,h);
  else if(c.kind=="BUTTON")put(y,x,w,"["+t+"]",a|(c.id==d->def?A_BOLD:0));
  else if(c.kind=="CHECK"||c.kind=="RADIO")put(y,x,w,(c.kind=="CHECK"?(c.check==2?"[-] ":c.check?"[x] ":"[ ] "):c.check?"(*) ":"( ) ")+t,a);
  else if(c.kind=="GROUP"||c.kind=="FRAME")frame(y,x,w,h,t);
  else if(c.kind=="EDIT"){auto ls=split(c.pass?S(c.text.size(),'*'):c.text,'\n');if(c.text.empty()&&!c.cue.empty())ls={c.cue};for(int j=0;j<h;j++){S q=get(ls,j+c.editTop);size_t start=min(q.size(),(size_t)c.editLeft);if(start)q=q.substr(start);start=0;if(h==1&&c.caret>=(size_t)w){start=min(q.size(),c.caret-w+1);while(start<q.size()&&(q[start]&0xc0)==0x80)++start;q=q.substr(start);}if(h==1&&(int)i==d->focus){cursorY=y;cursorX=x+min(w-1,(int)(c.caret>=start?c.caret-start:0));}put(y+j,x,w,S(w,' '),a|(c.bg.empty()&&c.fg.empty()?A_REVERSE:0));put(y+j,x,w,q,a|(c.bg.empty()&&c.fg.empty()?A_REVERSE:0));}}
  else if(c.kind=="LISTVIEW"){drawListView(c,y,x,w,h,a);}
  else if(c.kind=="TREEVIEW"){drawTree(c,y,x,w,h,a);}
  else if(c.kind=="LIST")listDraw(c,x,y,w,h,a);
  else if(c.kind=="COMBO")comboDraw(*d,c,b,a,cursorX,cursorY);
  else if(c.kind=="TAB"){S s;for(int j=0;j<(int)c.items.size();j++)s+=(j==c.sel?"[":" ")+c.items[j]+(j==c.sel?"]":" ");put(y,x,w,s,a);}
  else if(c.kind=="TOOLBAR"){drawToolbar(c,x,y,w,(int)i==d->focus);}
  else if(c.kind=="STATUSBAR"){drawStatus(c,x,y,w,d->w);}
  else if(c.kind=="MONTHCALENDAR"){mcDraw(c,x,y,w,h,a);}
  else if(c.kind=="SCROLLBAR"||c.kind=="UPDOWN"||c.kind=="DATETIMEPICKER"){drawNumeric(c,x,y,w,h,a);}
  else if(c.kind=="PROGRESS"||c.kind=="TRACKBAR"){int p=bound((c.pos-(double)c.low)*max(0,w-2)/max(1.0,c.high-(double)c.low),0,max(0,w-2));if(c.kind=="PROGRESS"&&!c.progressColor.empty()){put(y,x,w,"["+S(p,'#')+S(max(0,w-2-p),'-')+"]",a);int old=paintFg;paintFg=rgbCss(c.progressColor);put(y,x+1,p,S(p,'#'),a);paintFg=old;}else put(y,x,w,"["+S(p,'#')+S(max(0,w-2-p),'-')+"]",a);}
  
  else if(c.kind=="STATIC"||c.kind=="STATUSBAR"){auto ls=split(t,'\n');for(int j=0;j<h&&j<(int)ls.size();j++)put(y+j,x,w,ls[j],a);}
  else put(y,x,w,"["+c.kind+" unavailable]",A_DIM);
 }
 if(cursorY<clipTop||cursorY>=clipBottom)cursorX=-1;
 clipTop=-1;clipBottom=INT_MAX;
 if(l.contentH>l.h){basePaint(*d);int edge=l.x+l.w+1,top=l.y+1+extra;
  put(top,edge,1,l.offset>0?"^":"|",A_BOLD);
  put(top+l.h-1,edge,1,l.offset<l.contentH-l.h?"v":"|",A_BOLD);
  if(l.h>2)put(top+1+(l.h-3)*l.offset/max(1,l.contentH-l.h),edge,1,"#",A_BOLD);
 }
 if(auto cb=comboActive(*d)){comboDrawPopup(*d,*cb);cursorX=-1;}if(auto dp=dtpActive(*d)){dtpDraw(*d,*dp);cursorX=-1;}
 paintFg=paintBg=-1;paintFont=0;S help="Tab/Shift-Tab: focus  Enter/Space: activate  Esc: cancel";auto f=focused(*d);if(f&&f->kind=="LISTVIEW")help="Tab/Shift-Tab: focus  Arrows: row/column  Space: check  C: column";else if(f&&f->kind=="TREEVIEW")help="Tab/Shift-Tab: focus  Up/Down: select  Left/Right: close/open";else if(f&&f->kind=="MONTHCALENDAR")help="Tab/Shift-Tab: focus  Arrows: date  PgUp/PgDn: page  V: view  Enter: select";else if(f&&f->kind=="COMBO")help=f->comboOpen?"Arrows: choose  Enter: confirm  Esc: cancel":"Tab/Shift-Tab: focus  F4: drop-down  Esc: cancel";else if(f&&f->kind=="DATETIMEPICKER")help=f->dateOpen?"Arrows: date  PgUp/PgDn: month  Enter: select  Esc: close":"Tab/Shift-Tab: focus  Arrows: date  F4: calendar";if(l.contentH>l.h)help="Tab/Shift-Tab: focus  F7/F8: scroll form  Esc: cancel";if(extra)help+="  F10: menu";put(rows()-1,0,cols(),help,A_DIM);if(menuActive){drawMenu();cursorX=-1;}if(cursorX>=0){curs_set(1);wmove(stdscr,cursorY,cursorX);}else curs_set(0);wrefresh(stdscr);}
 void activate(D&d,C&c){if(!c.enabled)return;if(d.box){S token=d.token,key=d.key;int button=c.id;D result;result.key=key;ds.erase(key);order.erase(remove(order.begin(),order.end(),key),order.end());if(!active()&&!menuActive)close();event(result,"MSGBOX",num(token),str(button));dirty=true;return;}if(c.kind=="CHECK")c.check=(c.check+1)%(has(c.opts,"3STATE")?3:2);if(c.kind=="RADIO"){for(auto &q:d.controls)if(q.kind=="RADIO"&&q.group==c.group)q.check=0;c.check=1;}cmd(d,c,0,true);dirty=true;}
 void select(C&c,int n){c.sel=n>=0&&n<(int)c.items.size()?n:-1;c.selected.clear();if(c.sel>=0)c.selected.insert(c.sel);if(c.kind=="COMBO"){c.text=c.sel<0?"":c.items[c.sel];c.caret=c.anchor=c.text.size();c.typing=false;}}
 size_t prev(const S&s,size_t p){if(p){--p;while(p&&(s[p]&0xc0)==0x80)--p;}return p;}
 size_t nextchar(const S&s,size_t p){if(p<s.size()){++p;while(p<s.size()&&(s[p]&0xc0)==0x80)++p;}return p;}
 void edit(D&d,C&c,S insert){auto lo=min(c.anchor,c.caret),hi=max(c.anchor,c.caret);if(c.text.size()-(hi-lo)+insert.size()>(size_t)c.limit)return;if(!c.typing)undoSave(c);c.text.replace(lo,hi-lo,insert);c.caret=c.anchor=lo+insert.size();c.modified=true;if(c.kind=="COMBO"){comboMatch(c);cmd(d,c,6);cmd(d,c,5);}else{cmd(d,c,0x400);cmd(d,c,0x300);}dirty=true;}
 void key(wint_t k,bool special){dirty=true;if(special&&k==KEY_MOUSE){MEVENT e{};if(getmouse(&e)==0)mouse(e);return;}if(menuActive){menuKey(k,special);return;}D*d=active();if(!d||!d->enabled)return;if(special&&k==KEY_F(10)&&!d->menu.empty()){if(auto cb=comboActive(*d))comboClose(*d,*cb,false);if(auto dp=dtpActive(*d))dtpClose(*d,*dp);openBar(*d,0);return;}C*c=focused(*d);
 if(special&&k==KEY_RESIZE){revealFocus(*d);return;}
 if(special&&(k==KEY_F(7)||k==KEY_F(8))){auto l=layout(*d);if(l.contentH>l.h){pageDialog(*d,k==KEY_F(7)?-1:1);return;}}
 if(auto dp=dtpActive(*d))if(dtpPopupKey(*d,*dp,k,special))return;
 if(auto cb=comboActive(*d))if(comboPopupKey(*d,*cb,k,special))return;
 if(!special&&k==27){if(d->close){if(d->box){auto q=ctl(*d,2);if(!q)q=&d->controls[1];activate(*d,*q);}else event(*d,"CMD",2,"0");}return;}
 if((!special&&k==9)||(special&&k==KEY_BTAB)){tab(*d,special?-1:1);return;}
 bool enter=(!special&&(k==10||k==13))||(special&&k==KEY_ENTER);
 if(c&&focusable(*d,*c)){
 revealFocus(*d);keyNotes(*d,*c,k,special);
 if(listKey(*d,*c,k,special))return;
 if(comboKey(*d,*c,k,special))return;
 if(mcKey(*d,*c,k,special))return;
 if(trackKey(*d,*c,k,special))return;
 if(toolbarKey(*d,*c,k,special))return;
 if(numericKey(*d,*c,k,special))return;
 if(c->kind=="LISTVIEW"&&lvKey(*d,*c,k,special))return;
 if(c->kind=="TREEVIEW"&&tvKey(*d,*c,k,special))return;
 if(c->kind=="EDIT"||comboEdit(*c)){
 if(special&&k==KEY_LEFT){endTyping(*c);c->caret=c->anchor=prev(c->text,c->caret);return;}if(special&&k==KEY_RIGHT){endTyping(*c);c->caret=c->anchor=nextchar(c->text,c->caret);return;}if(special&&k==KEY_HOME){endTyping(*c);c->caret=c->anchor=0;return;}if(special&&k==KEY_END){endTyping(*c);c->caret=c->anchor=c->text.size();return;}
 if(!c->read){if((special&&k==KEY_BACKSPACE)||(!special&&(k==127||k==8))){endTyping(*c);if(c->caret==c->anchor)c->anchor=prev(c->text,c->caret);edit(*d,*c,"");return;}if(special&&k==KEY_DC){endTyping(*c);if(c->caret==c->anchor)c->anchor=nextchar(c->text,c->caret);edit(*d,*c,"");return;}if(enter&&has(c->opts,"MULTILINE")&&!has(c->opts,"NOWANTRETURN")){edit(*d,*c,"\n");return;}if(!special&&k>=32&&k!=127){if(has(c->opts,"NUMBER")&&(k<'0'||k>'9'))return;if(has(c->opts,"UPPER")&&k>='a'&&k<='z')k-=32;if(has(c->opts,"LOWER")&&k>='A'&&k<='Z')k+=32;char b[MB_LEN_MAX];mbstate_t st{};size_t n=wcrtomb(b,k,&st);if(n!=(size_t)-1){edit(*d,*c,S(b,n));c->typing=true;}return;}}}
 if((c->kind=="BUTTON"||c->kind=="CHECK"||c->kind=="RADIO")&&(enter||(!special&&k==32))){activate(*d,*c);return;}
 if(has("LIST COMBO TAB",c->kind)&&special&&has("258 259 260 261",str(k))&&!c->items.empty()){int n=bound(c->sel+((k==KEY_UP||k==KEY_LEFT)?-1:1),0,c->items.size()-1);if(n!=c->sel){if(c->kind=="TAB")note(*d,*c,"SELCHANGING");select(*c,n);if(c->kind=="TAB")note(*d,*c,"SELCHANGE");else if(c->kind=="COMBO"){cmd(*d,*c,9);cmd(*d,*c,1);}else if(c->kind=="LIST")cmd(*d,*c,1);}return;}
 if(c->kind=="TRACKBAR"&&special&&has("258 259 260 261",str(k))){int old=c->pos;c->pos=bound((N)c->pos+((k==KEY_UP||k==KEY_RIGHT)?c->line:-c->line),c->low,c->high);if(c->kind=="TRACKBAR"){note(*d,*c,"TRACK",str(c->pos)+FS+"ENDTRACK");}else note(*d,*c,"DELTAPOS",str(old)+FS+str(c->pos-old));return;}
 }
 if(enter){auto q=ctl(*d,d->def);if(q&&q->enabled&&q->visible)activate(*d,*q);else if(!d->box)event(*d,"CMD",1,"0");}
 }
 S op(D&d,C*c,S n,S a,S b,S z){
 int i=num(a),j=num(b);if(n=="exists")return "1";
 if(n=="reposition"&&!c)return "0";
 if(n=="color"||n=="pointFont"||n=="font")return colourOp(d,c,n,a,b,z);
 if(n=="getText")return c?((c->kind=="LIST"||(c->kind=="COMBO"&&comboList(*c)))?(c->sel<0?"":get(c->items,c->sel)):c->text):d.title;
 if(n=="setText"){if(c){c->typing=false;c->canUndo=false;c->editTop=c->editLeft=0;c->text=a;c->caret=c->anchor=0;if(c->kind=="COMBO"){comboMatch(*c);c->caret=c->anchor=c->text.size();}if(c->kind=="EDIT"){cmd(d,*c,0x400);cmd(d,*c,0x300);}}else d.title=a;return "1";}
 if(n=="kind")return c?c->kind:"";
 if(n=="show"||n=="hide"){if(c){if(n=="hide"){comboClose(d,*c,false,false);dtpClose(d,*c);}c->visible=n=="show";}else {if(n=="show")open();else {if(auto cb=comboActive(d))comboClose(d,*cb,false,false);if(auto dp=dtpActive(d))dtpClose(d,*dp);}d.shown=n=="show";}return "1";}
 if(n=="isVisible")return str(c?visible(d,*c):d.shown);
 if(n=="enable"){if(c){if(!i){comboClose(d,*c,false,false);dtpClose(d,*c);}c->enabled=i;}else {if(!i)if(auto dp=dtpActive(d))dtpClose(d,*dp);d.enabled=i;}return "1";}
 if(n=="isEnabled")return str(c?c->enabled:d.enabled);
 if(n=="focus"){if(c&&focusable(d,*c))focus(d,c-d.controls.data());return "1";}
 if(n=="focusId")return str(focused(d)?focused(d)->id:0);
 if(n=="tab"){tab(d,i==1?1:-1);return "1";}
 if(n=="tabStop"&&c){c->tab=i;return "1";}
 if(n=="default"){d.def=i;return "1";}
 if(n=="closeBox"){d.close=i;return "1";}
 if(n=="top"){raise(d);return "1";}
 if(n=="move"){if(c){c->x=i;c->y=j;}else{d.x=i;d.y=j;}return "1";}
 if(n=="size"){if(c){c->w=max(1,i);c->h=max(1,j);}else{d.w=max(1,i);d.h=max(1,j);}return "1";}
 if(n=="rect")return c?rect(c->x,c->y,c->w,c->h):rect(d.x,d.y,d.w,d.h);
 if(n=="clientRect")return rect(0,0,c?c->w:d.w,c?c->h:d.h);
 if(n=="origin")return "0 0 1";
 if(n=="idealSize"&&c&&c->kind=="DATETIMEPICKER")return "112 16";
 if(n=="textSize"||n=="idealSize")return str(a.size()*8)+" 16";
 if(n=="rowHeight")return "16";
 if(n=="pad")return "0 0 0 0";
 if(!c)return "";
 if(c->kind=="REBAR"&&n.rfind("rb.",0)==0)return rebarOp(d,*c,n.substr(3),a,b);
 if(c->kind=="STATUSBAR"&&n.rfind("sb.",0)==0)return statusOp(d,*c,n.substr(3),a,b);
 if(c->kind=="TOOLBAR"&&n.rfind("tb.",0)==0)return toolbarOp(*c,n.substr(3),a,b,z);
 if(c->kind=="MONTHCALENDAR"&&n.rfind("mc.",0)==0)return mcOp(d,*c,n,a,b);
 if(c->kind=="DATETIMEPICKER"&&n.rfind("dtp.",0)==0)return dateOp(d,*c,n,a,b);
 if(c->kind=="UPDOWN"&&n=="ud.buddy"){int old=c->buddy;if(!a.empty()&&ctl(d,i)&&ctl(d,i)->kind=="EDIT")c->buddy=i;return str(old);}
 if(c->kind=="UPDOWN"&&n=="ud.accel"){for(auto &entry:split(a,';')){auto v=split(entry,' ');if(v.size()>=2&&num(v[0])==0)c->udIncrement=bound(num(v[1]),1,INT_MAX);}return "1";}
 if(n.rfind("lv.",0)==0&&c->kind=="LISTVIEW")return lvOp(d,*c,n.substr(3),a,b,z);
 if(n.rfind("tv.",0)==0&&c->kind=="TREEVIEW")return tvOp(d,*c,n.substr(3),a,b,z);
 if(n=="isDropList")return str(c->kind=="COMBO"&&comboList(*c));
 if(n=="optUid"&&c->kind=="COMBO")return i>=0&&i<(int)c->itemIds.size()?str(c->itemIds[i]):"0";
 if(n=="sel")return str(min(c->caret,c->anchor)+1)+" "+str(max(c->caret,c->anchor)+1);
 if(n=="replaceSel"){endTyping(*c);edit(d,*c,a);return "1";}
 if(n=="cue"){c->cue=a;return "1";}if(n=="getCue")return c->cue;
 if(n=="line")return i>0?get(split(c->text,'\n'),i-1):"";
 if(n=="add"||n=="insert"){S t=n=="add"?a:b;int idx=n=="add"?(int)c->items.size():bound(i,0,c->items.size());if(n=="add"&&has(c->opts,"SORT")){idx=0;while(idx<(int)c->items.size()&&upper(c->items[idx])<=upper(t))++idx;}c->items.insert(c->items.begin()+idx,t);if(c->kind=="LIST")listInserted(*c,idx);else if(c->sel>=idx)++c->sel;if(c->kind=="COMBO"){c->itemIds.insert(c->itemIds.begin()+idx,++c->uid);if(comboEdit(*c))comboMatch(*c);if(c->comboOpen&&c->comboChoice>=idx)++c->comboChoice;}return str(idx);}
 if(n=="itemText")return i>=0?get(c->items,i):"";
 if(n=="find"||n=="selectText"){int start=n=="find"?j:-1;int r=-1;for(int k=1;k<=(int)c->items.size();k++){int p=(max(-1,start)+k)%c->items.size();S t=upper(c->items[p]),s=upper(a);if(z=="1"?t==s:t.compare(0,s.size(),s)==0){r=p;break;}}if(n=="selectText"&&(r>=0||c->kind!="COMBO")){select(*c,r);if(c->kind=="LIST")listEnsure(d,*c);}return str(r);}
 if(n=="selItems"){S out;for(int p:c->selected){if(!out.empty())out+=" ";out+=str(p+1);}return out;}
 if(n=="sb.range"){c->low=min(i,j);c->high=max(i,j);c->pos=bound(c->pos,c->low,c->high);return "1";}
 if(n=="sb.getRange"||n=="ud.range")return str(c->low)+" "+str(c->high);
 if(n=="sb.pos"){c->pos=bound(i,c->low,c->high);return "1";}
 if(n=="sb.getPos")return str(c->pos);
 if(n=="tab.ins"){int p=i<0?(int)c->items.size():bound(i,0,c->items.size());c->items.insert(c->items.begin()+p,b);if(c->sel<0)c->sel=0;return str(p);}
 if(n=="tab.text")return i>=0?get(c->items,i):"";
 if(n=="tab.setText"&&i>=0&&i<(int)c->items.size()){c->items[i]=b;return "1";}
 return ""; // unsupported operations do not report success
 }
 S msg(D&d,C&c,int n,N w,N l){
 if(c.kind=="COMBO"){S r=comboMsg(d,c,n,w,l);if(!r.empty())return r;}
 if(c.kind=="LIST"){S r=listMsg(d,c,n,w,l);if(!r.empty())return r;}
 S extra=extraMessage(d,c,n,w,l);if(!extra.empty())return extra;
 auto old=[&](int &v,N x){int p=v;v=bound(x,INT_MIN,INT_MAX);return str(p);};
 if(has("BUTTON CHECK RADIO",c.kind)){switch(n){case 0xf0:return str(c.check);case 0xf1:c.check=bound(w,0,2);return "0";case 0xf2:return str(c.check+(focused(d)==&c?8:0));case 0xf5:activate(d,c);return "0";}}
 if(c.kind=="EDIT"||comboEdit(c)){switch(n){case 0xb1:endTyping(c);c.anchor=w<0?c.caret:min((size_t)w,c.text.size());c.caret=l<0?c.text.size():min((size_t)l,c.text.size());return "1";case 0xb8:return str(c.modified);case 0xb9:c.modified=w!=0;return "0";case 0xba:return str(split(c.text,'\n').size());case 0xc5:c.limit=w>0?bound(w,1,1000000):1000000;return "0";case 0xcc:c.pass=w!=0;return "0";case 0xd2:return c.pass?"42":"0";case 0xcf:c.read=w!=0;return "1";case 0x303:edit(d,c,"");return "0";}}

 if(c.kind=="PROGRESS"){if(n==0x409){c.progressColor=bgrCss(l);return "0";}if(n==0x2001){c.bg=bgrCss(l);return "0";}switch(n){case 0x401:c.low=l&65535;c.high=(l>>16)&65535;break;case 0x406:c.low=w;c.high=l;break;case 0x407:return str(w?c.low:c.high);case 0x402:return old(c.pos,bound(w,c.low,max(c.low,c.high)));case 0x403:return old(c.pos,bound(c.pos+w,c.low,max(c.low,c.high)));case 0x404:return old(c.step,w);case 0x405:return old(c.pos,bound((N)c.pos+c.step,c.low,max(c.low,c.high)));case 0x408:return str(c.pos);default:return "0";}c.high=max(c.low,c.high);c.pos=bound(c.pos,c.low,c.high);}
 if(c.kind=="TRACKBAR"){switch(n){case 0x400:return str(c.pos);case 0x401:return str(c.low);case 0x402:return str(c.high);case 0x405:c.pos=bound(l,c.low,c.high);break;case 0x406:c.low=l&65535;c.high=(l>>16)&65535;break;case 0x407:c.low=l;break;case 0x408:c.high=l;break;case 0x415:{int p=trackPage(c);c.page=bound(l,0,INT_MAX);return str(p);}case 0x416:return str(trackPage(c));case 0x417:return old(c.line,l);case 0x418:return str(c.line);}c.high=max(c.low,c.high);c.pos=bound(c.pos,c.low,c.high);}
 if(c.kind=="UPDOWN"){switch(n){case 0x46f:c.low=bound(min(w,l),INT_MIN,INT_MAX);c.high=bound(max(w,l),INT_MIN,INT_MAX);udSet(d,c,c.pos);return "0";case 0x471:{int old=c.pos;udSet(d,c,l);return str(old);}case 0x472:return str(c.pos);case 0x46d:case 0x46e:return "10";}}
 if(c.kind=="LISTVIEW"){switch(n){case 0x1004:return str(c.records.size());case 0x1032:return str(count_if(c.records.begin(),c.records.end(),[](const LVRow&r){return r.sel;}));case 0x101d:return w>=0&&w<(N)c.columns.size()?str(c.columns[w].width):"0";case 0x1013:if(w>=0&&w<(N)c.records.size()){c.top=w;return "1";}return "0";}}
 if(c.kind=="TREEVIEW"){switch(n){case 0x1105:return str(c.nodes.size());case 0x1114:return tvOp(d,c,"top",str(l),"","");}}
 if(c.kind=="TAB"){switch(n){case 0x1304:return str(c.items.size());case 0x130b:case 0x132f:return str(c.sel);case 0x130c:if(w>=0&&w<(N)c.items.size())return old(c.sel,w);return "-1";case 0x1308:if(w<0||w>=(N)c.items.size())return "0";c.items.erase(c.items.begin()+w);c.sel=min(c.sel,(int)c.items.size()-1);return "1";case 0x1309:c.items.clear();c.sel=-1;return "1";}}
 return "0";
 }
 S command(S name,S payload){dirty=true;V v=split(payload,FS);for(auto &s:v)replace(s.begin(),s.end(),char(29),FS);S k=get(v,0),id=get(v,1),n=get(v,2),a=get(v,3),b=get(v,4),z=get(v,5);
 if(name=="create"){V rs=split(payload,RS);auto p=rec(rs[0]);D d;d.key=p["key"];d.title=p["title"];d.w=bound(num(p["cx"])*2,8,10000);d.h=bound(num(p["cy"])*2,16,10000);for(size_t j=1;j<rs.size();j++)add(d,rec(rs[j]));S r="2 2 "+str(d.w)+" "+str(d.h);ds[d.key]=move(d);return r;}
 if(name=="screen")return str(cols()*8)+" "+str(rows()*16);
 if(name=="measure")return str(k.size()*4)+" 8 "+str(k.size()*8)+" 16 2 2";
 if(name=="hasImage"||name=="image"||name=="keyDown")return "0";
 if(name=="topDialog"){auto d=active();return d?d->key:"";}
 if(name=="popupMenu"){if(menuActive)finishMenu(0);open();menuPopup=true;menuActive=true;menuToken=k;menuOwner="";menuTop=-1;menuX=bound(num(id)/8,0,max(0,cols()-1));menuY=bound(num(n)/16,0,max(0,rows()-1));menuStack={parseMenu(a)};menuChoice={firstMenu(menuStack.back())};if(menuChoice.back()<0)finishMenu(0);return "1";}
 if(name=="msgBox"){open();D d;d.key="-"+k;d.token=k;d.box=true;d.title=n;d.w=480;d.h=160;C c;c.kind="STATIC";c.id=-1;c.text=id;for(size_t p=55;p<c.text.size();){auto q=c.text.rfind(' ',p);if(q==S::npos||p-q>30)q=p;c.text[q]='\n';p=q+55;}c.w=464;c.h=112;d.controls.push_back(c);V opts;S modes=upper(a);if(modes=="YESNO")opts={"6:Yes","7:No"};else if(modes=="YESNOCANCEL")opts={"6:Yes","7:No","2:Cancel"};else if(modes=="OKCANCEL")opts={"1:OK","2:Cancel"};else if(modes=="RETRYCANCEL")opts={"4:Retry","2:Cancel"};else if(modes=="ABORTRETRYIGNORE")opts={"3:Abort","4:Retry","5:Ignore"};else if(modes=="CANCELTRYCONTINUE")opts={"2:Cancel","10:Try Again","11:Continue"};else opts={"1:OK"};for(size_t i=0;i<opts.size();i++){auto q=split(opts[i],':');C t;t.kind="BUTTON";t.id=num(q[0]);t.text=q[1];t.x=i*144;t.y=128;t.w=136;t.h=16;d.controls.push_back(t);}d.focus=1;d.shown=true;raise(d);ds[d.key]=move(d);return "1";}
 auto f=ds.find(k);if(f==ds.end())return name=="op"&&n=="exists"?"0":"";
 D&d=f->second;
 if(name=="setMenu"){if(menuActive&&!menuPopup&&menuOwner==k)finishMenu(0);d.menu=parseMenu(id);return "1";}
 if(name=="addControl"){auto p=payload.find(RS);if(p!=S::npos)add(d,rec(payload.substr(p+1)));return "";}
 if(name=="show"){if(upper(id)=="HIDE"){if(auto dp=dtpActive(d))dtpClose(d,*dp);if(auto cb=comboActive(d))comboClose(d,*cb,false,false);if(menuActive&&!menuPopup&&menuOwner==k)finishMenu(0);d.shown=false;if(!active()&&!menuActive)close();}else {open();d.shown=true;raise(d);if(d.focus<0)tab(d,1);}return "1";}
 if(name=="destroy"){if(menuActive&&!menuPopup&&menuOwner==k)finishMenu(0);ds.erase(f);order.erase(remove(order.begin(),order.end(),k),order.end());{lock_guard<mutex> l(m);events.erase(remove_if(events.begin(),events.end(),[&](const S&e){return e.compare(0,k.size()+1,k+FS)==0;}),events.end());}if(!active()&&!menuActive)close();return "1";}
 if(name=="sub"){d.subs.insert(id+"."+n);return "1";}
 C*c=ctl(d,num(id));if(name=="op"){if(num(id)&&!c)return n=="exists"?"0":"";return op(d,c,n,a,b,z);}if(name=="msg"&&c)return msg(d,*c,num(n),num(a),num(b));return "";
 }
 void loop(){while(true){deque<packaged_task<S()>> batch;{unique_lock<mutex> l(m);cv.wait_for(l,20ms,[&]{return stopping||!jobs.empty();});if(stopping&&jobs.empty())break;batch.swap(jobs);}for(auto &j:batch)j();if(screen&&!active()&&!menuActive)close();if(screen){if(dirty){render();dirty=false;}wint_t k;int r=wget_wch(stdscr,&k);if(r!=ERR){key(k,r==KEY_CODE_YES);}}}close();}
};
 mutex global;Engine* instance=nullptr;
 Engine& engine(){lock_guard<mutex> l(global);if(!instance)instance=new Engine;return *instance;}
 RexxRoutine2(RexxStringObject,oodnc_call,CSTRING,name,RexxStringObject,payload){
 try{S r=engine().call(name,S(context->StringData(payload),context->StringLength(payload)));return context->NewString(r.data(),r.size());}
 catch(const exception&e){context->RaiseException1(Rexx_Error_Execution_user_defined,context->String(e.what()));return context->NullString();}}
 RexxRoutine1(RexxStringObject,oodnc_next,int,ms){S r=engine().next(ms);return context->NewString(r.data(),r.size());}
 void RexxEntry oodnc_unload(RexxThreadContext*){lock_guard<mutex> l(global);delete instance;instance=nullptr;}
 RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(oodnc_call,oodnc_call),REXX_TYPED_ROUTINE(oodnc_next,oodnc_next),REXX_LAST_ROUTINE()};
 RexxPackageEntry oodnc_package_entry={STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,"oodnc","0.1.15",NULL,oodnc_unload,routines,NULL};
 OOREXX_GET_PACKAGE(oodnc);
