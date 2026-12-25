// Terminal interaction. Menu rows retain their original command IDs.
 struct Box {int x,y,w,h;bool hit(int px,int py)const{return px>=x&&py>=y&&px<x+w&&py<y+h;}};
 Box controlBox(D&d,C&c,Layout l){
  int extra=d.menu.empty()?0:1;
  auto [parent,index]=rbOwner(d,c.id);
  if(parent){auto base=controlBox(d,*parent,l);for(auto q:rbBoxes(*parent,base.w,rbRowCells(l),l.sx))if(q.index==index){int pre=rbPrefix(parent->bands[index],q.w);return {base.x+q.x+pre,base.y+q.y,max(0,q.w-pre),min(1,max(0,base.h-q.y))};}return {0,0,0,0};}
  if(has("REBAR TOOLBAR",c.kind)){
   int h=c.kind=="REBAR"?min(l.h,max(1,rbRows(c)*rbRowCells(l))):1;
   if(!has(c.opts,"CCS_NOPARENTALIGN")&&!has(c.opts,"CCS_NORESIZE"))return {l.x+1,l.y+1+extra-l.offset+(has(c.opts,"CCS_BOTTOM")?l.contentH-h:0),l.w,h};
   int x=bound((N)(c.x*l.sx),0,l.w),y=bound((N)(c.y*l.sy),0,l.contentH),w=min(max(1,(int)(c.w*l.sx)),l.w-x);
   return {l.x+1+x,l.y+1+extra+y-l.offset,w,min(h,l.contentH-y)};
  }
  if(c.kind=="STATUSBAR"){int h=min(l.h,max(1,(int)(c.barHeight*l.sy)));return {l.x+1,l.y+1+extra+l.contentH-h-l.offset,l.w,h};}
  if(c.kind=="UPDOWN"&&c.buddy&&(has(c.opts,"RIGHT")||has(c.opts,"LEFT"))){auto q=ctl(d,c.buddy);if(q&&q!=&c&&q->kind=="EDIT"){auto b=controlBox(d,*q,l);int w=min(3,b.w);return {has(c.opts,"RIGHT")?b.x+b.w-w:b.x,b.y,w,b.h};}}
  int x=l.x+1+(int)(c.x*l.sx),y=l.y+1+extra+(int)(c.y*l.sy)-l.offset;
  int w=max(1,(int)(c.w*l.sx)),h=max(1,(int)(c.h*l.sy));
  if(c.kind=="COMBO")h=1;
  if(l.contentH>l.h&&has("LIST LISTVIEW TREEVIEW",c.kind))h=min(h,l.h);
  if(x<l.x+1||y+l.offset<l.y+1+extra||x>l.x+l.w||y+l.offset>l.y+l.contentH+extra)return {x,y,0,0};
  return {x,y,min(w,l.x+l.w+1-x),min(h,l.y+l.contentH+1+extra-y-l.offset)};
 }
 vector<MenuItem> parseMenu(S data){
  vector<MenuItem> root;vector<vector<MenuItem>*> path{&root};
  for(auto&s:split(data,RS)){if(s.empty())continue;auto v=split(s,FS);if(v.size()<4)continue;N depth=num(v[0]);if(depth<0||depth>=(N)path.size()||depth>64)continue;path.resize(depth+1);auto *items=path.back();items->push_back({(int)num(v[1]),get(v,2),upper(get(v,3)),{}});path.push_back(&items->back().kids);}
  return root;
 }
 bool menuEnabled(const MenuItem&m){return !has(m.flags,"SEPARATOR")&&!has(m.flags,"DISABLED")&&!has(m.flags,"GRAYED");}
 int firstMenu(const vector<MenuItem>&v){for(int i=0;i<(int)v.size();i++)if(menuEnabled(v[i]))return i;return -1;}
 int moveMenuChoice(const vector<MenuItem>&v,int at,int dir){if(v.empty())return -1;int n=v.size();for(int k=0;k<n;k++){at=(at+dir+n)%n;if(menuEnabled(v[at]))return at;}return -1;}
 S menuLabel(const MenuItem&m){return label(get(split(m.text,'\t'),0));}
 vector<Box> barBoxes(D&d,Layout l){vector<Box> out;int x=l.x+1;for(auto&m:d.menu){int w=min(max(0,l.x+l.w+1-x),(int)menuLabel(m).size()+2);out.push_back({x,l.y+1,w,1});x+=w;}return out;}
 void drawMenuBar(D&d,Layout l){auto bs=barBoxes(d,l);for(size_t i=0;i<bs.size();i++){auto b=bs[i];auto &m=d.menu[i];put(b.y,b.x,b.w," "+menuLabel(m)+" ",!menuEnabled(m)?A_DIM:(menuActive&&menuOwner==d.key&&menuTop==(int)i)?A_REVERSE:A_BOLD);}}
 void finishMenu(int id){if(!menuActive)return;bool popup=menuPopup;S owner=menuOwner,tok=menuToken;menuActive=menuPopup=false;menuStack.clear();menuChoice.clear();menuOwner.clear();menuTop=-1;dirty=true;if(popup){D result;result.key="-"+tok;if(!active())close();event(result,"MSGBOX",num(tok),str(id));}else if(id){auto p=ds.find(owner);if(p!=ds.end())event(p->second,"CMD",id,"0");}}
 void openBar(D&d,int idx){if(idx<0||idx>=(int)d.menu.size()||!menuEnabled(d.menu[idx])){idx=firstMenu(d.menu);if(idx<0)return;}if(menuActive&&menuPopup)finishMenu(0);auto &m=d.menu[idx];menuActive=true;menuPopup=false;menuOwner=d.key;menuTop=idx;auto b=barBoxes(d,layout(d))[idx];menuX=b.x;menuY=b.y+1;menuStack={m.kids};menuChoice={firstMenu(m.kids)};dirty=true;if(m.kids.empty())finishMenu(m.id);}
 Box menuBox(){int w=12,h=0;if(!menuStack.empty()){auto&v=menuStack.back();h=v.size()+2;for(auto&m:v)w=max(w,(int)menuLabel(m).size()+8+(int)get(split(m.text,'\t'),1).size());}w=min(w,max(1,cols()));h=min(h,max(1,rows()-1));return {bound(menuX,0,max(0,cols()-w)),bound(menuY,0,max(0,rows()-1-h)),w,h};}
 int menuOffset(Box b){if(menuChoice.empty())return 0;int sel=menuChoice.back();return max(0,sel-max(0,b.h-3));}
 void drawMenu(){if(!menuActive||menuStack.empty())return;auto b=menuBox();for(int j=0;j<b.h;j++)put(b.y+j,b.x,b.w,S(b.w,' '));frame(b.y,b.x,b.w,b.h,"");auto&items=menuStack.back();int off=menuOffset(b);for(int j=0;j<b.h-2&&j+off<(int)items.size();j++){int i=j+off;auto&m=items[i];S s;if(has(m.flags,"SEPARATOR"))s=S(max(0,b.w-2),'-');else {s=(has(m.flags,"CHECKED")?"* ":"  ")+menuLabel(m);if(!m.kids.empty())s+=" >";else if(!get(split(m.text,'\t'),1).empty())s+=" "+get(split(m.text,'\t'),1);}unsigned a=!menuEnabled(m)?A_DIM:i==menuChoice.back()?A_REVERSE:0;put(b.y+j+1,b.x+1,b.w-2,S(max(0,b.w-2),' '),a);put(b.y+j+1,b.x+1,b.w-2,s,a);}put(rows()-1,0,cols(),"Menu: arrows / Enter  Esc: close",A_DIM);}
 void pickMenu(){if(menuStack.empty())return;auto&v=menuStack.back();int i=menuChoice.back();if(i<0||i>=(int)v.size()||!menuEnabled(v[i]))return;auto item=v[i];if(item.kids.empty())finishMenu(item.id);else{menuStack.push_back(move(item.kids));menuChoice.push_back(firstMenu(menuStack.back()));}}
 void menuKey(wint_t k,bool special){
  if(!menuActive||menuStack.empty())return;
  dirty=true;
  if((!special&&k==27)||(special&&k==KEY_F(10))){finishMenu(0);return;}
  if(special&&(k==KEY_UP||k==KEY_DOWN)){menuChoice.back()=moveMenuChoice(menuStack.back(),menuChoice.back(),k==KEY_DOWN?1:-1);return;}
  if(special&&k==KEY_LEFT&&menuStack.size()>1){menuStack.pop_back();menuChoice.pop_back();return;}
  if(special&&k==KEY_RIGHT){int i=menuChoice.back();if(i>=0&&!menuStack.back()[i].kids.empty()){pickMenu();return;}}
  if(special&&(k==KEY_LEFT||k==KEY_RIGHT)&&!menuPopup){auto it=ds.find(menuOwner);if(it!=ds.end())openBar(it->second,moveMenuChoice(it->second.menu,menuTop,k==KEY_RIGHT?1:-1));return;}
  if((!special&&(k==10||k==13||k==' '))||(special&&k==KEY_ENTER)){pickMenu();return;}
 }
 bool menuMouse(int x,int y){
  D*d=active();if(d&&!d->menu.empty()){auto bs=barBoxes(*d,layout(*d));for(int i=0;i<(int)bs.size();i++)if(bs[i].hit(x,y)){if(menuEnabled(d->menu[i])){if(menuActive&&!menuPopup&&menuOwner==d->key&&menuTop==i)finishMenu(0);else openBar(*d,i);}return true;}}
  if(!menuActive)return false;
  auto b=menuBox();if(b.hit(x,y)){int i=y-b.y-1+menuOffset(b);if(y>b.y&&y<b.y+b.h-1&&i>=0&&i<(int)menuStack.back().size()&&menuEnabled(menuStack.back()[i])){menuChoice.back()=i;pickMenu();}return true;}finishMenu(0);return true;
 }
 S hotOwner;int hotId=0;S lastClickOwner;int lastClickId=0,lastClickX=-1,lastClickY=-1,lastClickButton=0;chrono::steady_clock::time_point lastClick{},lastHit{};
 void hot(D&d,int id){if(hotOwner==d.key&&hotId==id)return;if(hotId){auto it=ds.find(hotOwner);if(it!=ds.end())if(auto c=ctl(it->second,hotId))note(it->second,*c,"HOTITEM","0");}hotOwner=d.key;hotId=id;if(id)if(auto c=ctl(d,id))note(d,*c,"HOTITEM","1");}
 int toolbarAt(C&c,int x,int w){for(auto [i,p]:tbPositions(c,w))if(x>=p&&x<p+(int)tbLabel(c.buttons[i]).size())return c.buttons[i].style.count("SEP")?-1:i;return -1;}
 int statusPart(C&c,int x,int w,int dw){if(c.simple)return 1;int left=0;for(int i=0;i<(int)c.parts.size();++i){int right=c.parts[i].edge<0?w:bound((N)c.parts[i].edge*w/max(1,dw),left,w);if(x>=left&&x<right)return i+1;left=right;}return 0;}
 void mouse(MEVENT&e){
  bool left=e.bstate&(BUTTON1_RELEASED|BUTTON1_CLICKED|BUTTON1_DOUBLE_CLICKED),right=e.bstate&(BUTTON3_RELEASED|BUTTON3_CLICKED|BUTTON3_DOUBLE_CLICKED),motion=e.bstate&REPORT_MOUSE_POSITION;
  D*d=active();if(!d||!d->enabled)return;auto l=layout(*d);
  if(menuActive){if(left)menuMouse(e.x,e.y);return;}if(dtpPopupMouse(*d,e.x,e.y,left))return;if(comboPopupMouse(*d,e.x,e.y,left))return;if(left&&menuMouse(e.x,e.y))return;
  int top=l.y+1+(d->menu.empty()?0:1),bottom=top+l.h;
  if(l.contentH>l.h&&left&&e.x==l.x+l.w+1&&e.y>=top&&e.y<bottom){
   pageDialog(*d,e.y<top+l.h/2?-1:1);return;
  }
  if(e.y<top||e.y>=bottom){hot(*d,0);return;}
  int hit=-1;for(int i=(int)d->controls.size()-1;i>=0;--i){auto &c=d->controls[i];if(visible(*d,c)&&c.enabled&&controlBox(*d,c,l).hit(e.x,e.y)&&(!has("STATIC GROUP FRAME REBAR",c.kind))){hit=i;break;}}
  hot(*d,hit>=0&&has("BUTTON CHECK RADIO",d->controls[hit].kind)?d->controls[hit].id:0);
  auto now=chrono::steady_clock::now();
  for(auto &bar:d->controls)if(bar.kind=="REBAR"&&visible(*d,bar)&&bar.enabled){
   auto base=controlBox(*d,bar,l);if(!base.hit(e.x,e.y))continue;int x=e.x-base.x,y=e.y-base.y;
   int band=0;bool grip=false;for(auto q:rbBoxes(bar,base.w,rbRowCells(l),l.sx))if(x>=q.x&&x<q.x+q.w&&y>=q.y&&y<q.y+q.h){band=q.index+1;grip=!bar.bands[q.index].style.count("NOGRIPPER")&&x==q.x;break;}
   if(motion&&now-lastHit>=50ms){note(*d,bar,"NCHITTEST",str(band)+FS+str(x*8)+" "+str(y*16));lastHit=now;}
   if(left&&grip)note(*d,bar,"RELEASED");
  }
  if(hit<0||(!left&&!right))return;
  auto &c=d->controls[hit];auto b=controlBox(*d,c,l);int x=e.x-b.x,y=e.y-b.y;
  int which=right?3:1;bool dbl=(e.bstate&(BUTTON1_DOUBLE_CLICKED|BUTTON3_DOUBLE_CLICKED))||(lastClickOwner==d->key&&lastClickId==c.id&&lastClickButton==which&&lastClickX==e.x&&lastClickY==e.y&&now-lastClick<500ms);
  lastClickOwner=d->key;lastClickId=c.id;lastClickX=e.x;lastClickY=e.y;lastClickButton=which;lastClick=now;
  if(c.kind=="STATUSBAR"){int part=statusPart(c,x,b.w,d->w);note(*d,c,right?(dbl?"SBRDBLCLK":"SBRCLICK"):(dbl?"SBDBLCLK":"SBCLICK"),str(part)+FS+str(x*8)+" "+str(y*16));return;}
  if(c.kind=="TOOLBAR"){int i=toolbarAt(c,x,b.w);N cmdId=i<0?-1:c.buttons[i].cmd;S extra=str(cmdId)+FS+str(e.x*8)+" "+str(e.y*16);
   if(right){note(*d,c,dbl?"TBRDBLCLK":"TBRCLICK",extra);return;}
   if(i>=0&&tbActive(c.buttons[i])){focus(*d,hit,false);note(*d,c,"RELEASED");c.barSel=i;tbActivate(*d,c,i);}
   note(*d,c,"TBCLICK",extra);if(i<0&&dbl&&has(c.opts,"CCS_ADJUSTABLE"))event(*d,"NOTIFY",c.id,"TBCUSTOMIZE","");
   return;
  }
  if(right||!focusable(*d,c))return;
  focus(*d,hit,false);
  {
   if(mcMouse(*d,c,x,y,b.w,b.h))return;
   if(numericMouse(*d,c,x,y,b.w,b.h))return;
   if(has("BUTTON CHECK RADIO",c.kind)){activate(*d,c);return;}
   if(c.kind=="EDIT"){if(!has(c.opts,"MULTILINE")){size_t start=c.caret>=(size_t)b.w?min(c.text.size(),c.caret-b.w+1):0;while(start<c.text.size()&&(c.text[start]&0xc0)==0x80)++start;size_t pos=min(c.text.size(),start+(size_t)x);while(pos&&pos<c.text.size()&&(c.text[pos]&0xc0)==0x80)--pos;c.caret=c.anchor=pos;}return;}
   if(c.kind=="LIST"){listMouse(*d,c,c.top+y,dbl);return;}
   if(c.kind=="COMBO"){comboMouse(*d,c,x,b.w);return;}
   if(c.kind=="TAB"){int pos=0;for(int t=0;t<(int)c.items.size();t++){int w=c.items[t].size()+2;if(x>=pos&&x<pos+w&&t!=c.sel){note(*d,c,"SELCHANGING");select(c,t);note(*d,c,"SELCHANGE");return;}pos+=w;}return;}
   if(c.kind=="TRACKBAR"){c.pos=bound(c.low+(N)(c.high-c.low)*bound(x-1,0,max(0,b.w-2))/max(1,b.w-2),c.low,c.high);note(*d,c,"TRACK",str(c.pos)+FS+"ENDTRACK");return;}
   if(c.kind=="LISTVIEW"){int pre=c.extended.count("CHECKBOXES")?4:2;bool header=c.view=="REPORT"&&!c.columns.empty()&&b.h>=2;if(header&&y==0){int p=pre;auto widths=columnWidths(c,max(0,b.w-pre));for(int col=0;col<(int)c.columns.size();col++){if(x>=p&&x<p+widths[col]){c.column=col;note(*d,c,"COLUMNCLICK",str(col));break;}p+=widths[col];}return;}int r=c.top+y-(header?1:0);if(rowOK(c,r)){lvPick(*d,c,r);if(x<pre&&c.extended.count("CHECKBOXES"))lvCheck(*d,c,r,!c.records[r].checked);}return;}
   if(c.kind=="TREEVIEW"){auto v=treeRows(c);int r=c.top+y;if(r>=0&&r<(int)v.size()){auto [id,depth]=v[r];auto&nd=c.nodes.at(id);int indent=min(b.w/2,depth*max(1,c.indent/8));if(!nd.kids.empty()&&x>=indent&&x<indent+2)tvOpen(*d,c,id,"TOGGLE");else tvSelect(*d,c,id,"MOUSE");}return;}
  }
 }
