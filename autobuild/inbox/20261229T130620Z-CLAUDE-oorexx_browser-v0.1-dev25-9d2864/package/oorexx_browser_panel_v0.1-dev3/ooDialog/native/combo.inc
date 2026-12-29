// Terminal combo control; a provisional popup index is never committed on Escape.
 bool comboList(C&c){return has(c.opts,"LIST")&&!has(c.opts,"SIMPLE");}
 bool comboEdit(C&c){return c.kind=="COMBO"&&!comboList(c);}
 void comboMatch(C&c){if(c.sel>=0&&c.sel<(int)c.items.size()&&c.items[c.sel]==c.text){c.selected={c.sel};return;}c.sel=-1;c.selected.clear();for(int i=0;i<(int)c.items.size();++i)if(c.items[i]==c.text){c.sel=i;c.selected.insert(i);break;}}
 C* comboActive(D&d){for(auto &c:d.controls)if(c.kind=="COMBO"&&c.comboOpen&&visible(d,c)&&c.enabled)return &c;return nullptr;}
 Box comboPopup(D&d,C&c){auto b=controlBox(d,c,layout(d));int below=max(0,rows()-1-(b.y+1)),above=max(0,b.y);int want=min(10,max(3,(int)c.items.size()+2)),h=min(want,max(below,above));if(h<3||b.w<3)return {0,0,0,0};int w=min(cols()-b.x,max(b.w,min(cols(),(int)(((N)c.extent+7)/8))));return {b.x,below>=h?b.y+1:b.y-h,w,h};}
 void comboScroll(D&d,C&c){auto b=comboPopup(d,c);int count=max(1,b.h-2);c.comboChoice=bound(c.comboChoice,0,max(0,(int)c.items.size()-1));c.top=bound(c.top,0,max(0,(int)c.items.size()-count));if(c.comboChoice<c.top)c.top=c.comboChoice;if(c.comboChoice>=c.top+count)c.top=c.comboChoice-count+1;}
 void comboClose(D&d,C&c,bool accept,bool user=true){if(!c.comboOpen)return;c.comboOpen=false;if(accept&&c.comboChoice>=0&&c.comboChoice<(int)c.items.size()){int before=c.sel;select(c,c.comboChoice);cmd(d,c,9);if(c.sel!=before)cmd(d,c,1);}else if(user)cmd(d,c,10);cmd(d,c,8);}
 bool comboOpen(D&d,C&c){if(c.comboOpen)return true;if(!visible(d,c)||!c.enabled)return false;focus(d,(int)(&c-d.controls.data()));auto b=comboPopup(d,c);if(b.h<3)return false;
  if(auto q=comboActive(d))comboClose(d,*q,false);
  c.comboOpen=true;c.comboChoice=c.sel<0?0:c.sel;comboScroll(d,c);cmd(d,c,7);return true;}
 void comboCommitted(D&d,C&c,int n){if(n<0||n>=(int)c.items.size()||n==c.sel)return;select(c,n);cmd(d,c,9);cmd(d,c,1);}
 void comboDraw(D&d,C&c,Box b,unsigned a,int&cursorX,int&cursorY){int w=max(0,b.w-3),y=b.y,x=b.x;S t=c.text.empty()?c.cue:c.text;
  if(comboList(c))t=c.sel>=0?get(c.items,c.sel):c.cue;
  size_t start=0;if(comboEdit(c)&&w&&c.caret>=(size_t)w){start=min(t.size(),c.caret-w+1);while(start<t.size()&&(t[start]&0xc0)==0x80)++start;}
  put(y,x,b.w,S(b.w,' '),a);put(y,x,w,t.substr(start),a|(c.text.empty()?A_DIM:0));put(y,x+w,b.w-w,"[v]",A_BOLD|a);
  if(comboEdit(c)&&focused(d)==&c&&!c.comboOpen&&w>0){cursorX=x+min(w-1,(int)(c.caret>=start?c.caret-start:0));cursorY=y;}
 }
 void comboDrawPopup(D&d,C&c){auto b=comboPopup(d,c);if(b.h<3||b.w<3)return;comboScroll(d,c);controlPaint(d,c);
  for(int y=0;y<b.h;++y)put(b.y+y,b.x,b.w,S(b.w,' '));
  frame(b.y,b.x,b.w,b.h,"");if(c.top>0)put(b.y,b.x+b.w-2,1,"^",A_BOLD);if(c.top+b.h-2<(int)c.items.size())put(b.y+b.h-1,b.x+b.w-2,1,"v",A_BOLD);
  for(int j=0;j<b.h-2&&j+c.top<(int)c.items.size();++j){int i=j+c.top;unsigned a=i==c.comboChoice?A_REVERSE:0;put(b.y+j+1,b.x+1,b.w-2,S(b.w-2,' '),a);put(b.y+j+1,b.x+1,b.w-2,c.items[i],a);}
 }
 bool comboPopupKey(D&d,C&c,wint_t k,bool special){
  if(!c.comboOpen)return false;
  if((!special&&k==27)||(special&&k==KEY_F(4))){comboClose(d,c,false);return true;}
  if((!special&&k==9)||(special&&k==KEY_BTAB)){comboClose(d,c,false);tab(d,special?-1:1);return true;}
  if((!special&&(k==10||k==13||k==' '))||(special&&k==KEY_ENTER)){comboClose(d,c,true);return true;}
  if(special){auto b=comboPopup(d,c);int n=c.comboChoice;switch(k){case KEY_UP:--n;break;case KEY_DOWN:++n;break;case KEY_HOME:n=0;break;case KEY_END:n=c.items.size()-1;break;case KEY_PPAGE:n-=max(1,b.h-2);break;case KEY_NPAGE:n+=max(1,b.h-2);break;default:return true;}c.comboChoice=bound(n,0,max(0,(int)c.items.size()-1));comboScroll(d,c);return true;}
  if(k>=32&&k<127&&!c.items.empty()){char first=toupper((unsigned char)k);for(int i=1;i<=(int)c.items.size();i++){int n=(c.comboChoice+i)%c.items.size();if(!c.items[n].empty()&&toupper((unsigned char)c.items[n][0])==first){c.comboChoice=n;comboScroll(d,c);break;}}}
  return true;
 }
 bool comboKey(D&d,C&c,wint_t k,bool special){if(c.kind!="COMBO")return false;if((special&&k==KEY_F(4))||(!special&&k==' '&&comboList(c))){comboOpen(d,c);return true;}
  if(special&&(k==KEY_UP||k==KEY_DOWN||(comboList(c)&&(k==KEY_HOME||k==KEY_END||k==KEY_LEFT||k==KEY_RIGHT)))){if(!c.items.empty()){int n=k==KEY_HOME?0:k==KEY_END?(int)c.items.size()-1:bound(c.sel+(k==KEY_UP||k==KEY_LEFT?-1:1),0,c.items.size()-1);comboCommitted(d,c,n);}return true;}
  if(comboList(c)&&!special&&k>=32&&k<127&&!c.items.empty()){char first=toupper((unsigned char)k);for(int i=1;i<=(int)c.items.size();++i){int n=(c.sel+i)%c.items.size();if(!c.items[n].empty()&&toupper((unsigned char)c.items[n][0])==first){comboCommitted(d,c,n);break;}}return true;}
  return false;
 }
 bool comboPopupMouse(D&d,int x,int y,bool left){auto c=comboActive(d);if(!c||!left)return false;auto pop=comboPopup(d,*c),field=controlBox(d,*c,layout(d));if(pop.hit(x,y)){int i=c->top+y-pop.y-1;if(y>pop.y&&y<pop.y+pop.h-1&&i>=0&&i<(int)c->items.size()){c->comboChoice=i;comboClose(d,*c,true);}else if(y==pop.y){c->comboChoice=max(0,c->top-1);comboScroll(d,*c);}else if(y==pop.y+pop.h-1){c->comboChoice=min((int)c->items.size()-1,c->top+pop.h-2);comboScroll(d,*c);}return true;}
  comboClose(d,*c,false);return field.hit(x,y);}
 void comboMouse(D&d,C&c,int x,int w){if(comboList(c)||x>=max(0,w-3)){comboOpen(d,c);return;}int width=max(1,w-3);size_t start=c.caret>=(size_t)width?min(c.text.size(),c.caret-width+1):0;while(start<c.text.size()&&(c.text[start]&0xc0)==0x80)++start;size_t pos=min(c.text.size(),start+(size_t)x);while(pos&&pos<c.text.size()&&(c.text[pos]&0xc0)==0x80)--pos;c.caret=c.anchor=pos;}
 S comboMsg(D&d,C&c,int n,N w,N l){switch(n){
  case 0x146:return str(c.items.size());
  case 0x147:return str(c.sel);
  case 0x14f:if(w)return str(comboOpen(d,c));comboClose(d,c,false,false);return "1";
  case 0x157:return str(c.comboOpen);
  case 0x142:if(comboList(c))return "-1";{int a=l&65535,b=(l>>16)&65535;if(a==65535)c.caret=c.anchor;else{c.anchor=min((size_t)a,c.text.size());c.caret=b==65535?c.text.size():min((size_t)b,c.text.size());}return "1";}
  case 0x141:if(comboList(c))return "-1";return str(min(c.anchor,c.caret)+(N)max(c.anchor,c.caret)*65536);
  case 0x144:if(w<0||w>=(N)c.items.size())return "-1";{int old=c.sel;c.items.erase(c.items.begin()+w);c.itemIds.erase(c.itemIds.begin()+w);if(old>=0){select(c,old==w?-1:old>w?old-1:old);}else if(comboEdit(c))comboMatch(c);c.top=bound(c.top,0,max(0,(int)c.items.size()-1));if(c.comboOpen)comboScroll(d,c);return str(c.items.size());}
  case 0x14b:c.items.clear();c.itemIds.clear();select(c,-1);c.top=0;comboClose(d,c,false,false);return "0";
  case 0x14e:select(c,w>=0&&w<(N)c.items.size()?(int)w:-1);if(c.comboOpen){c.comboChoice=max(0,c.sel);comboScroll(d,c);}return str(c.sel);
  case 0x15c:if(w<0||w>=(N)c.items.size())return "-1";c.top=(int)w;return "0";
  }return "";}
