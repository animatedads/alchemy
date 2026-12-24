// ListBox: the shared file dialog is itself a UserDialog using these controls.
// Multiple selection retains a separate caret and a set of selected indices.
 bool listMulti(C&c){return has(c.opts,"MULTI")||has(c.opts,"EXTENDEDSEL");}
 void listEnsure(D&d,C&c){int h=max(1,controlBox(d,c,layout(d)).h);c.top=bound(c.top,0,max(0,(int)c.items.size()-1));if(c.sel>=c.top+h)c.top=c.sel-h+1;if(c.sel>=0&&c.sel<c.top)c.top=c.sel;}
 void listDraw(C&c,int x,int y,int w,int h,unsigned a){for(int j=0;j<h&&j+c.top<(int)c.items.size();j++){int i=j+c.top;bool caret=i==c.sel,chosen=c.selected.count(i);S prefix=listMulti(c)?(caret?">":" ")+(S)(chosen?"[x] ":"[ ] "):caret?"> ":"  ";unsigned attr=(a&A_DIM)|(chosen?A_REVERSE:0)|(caret?A_BOLD:0);if(caret&&(a&A_REVERSE))attr|=A_REVERSE;put(y+j,x,w,prefix+c.items[i],attr);}}
 void listSet(D&d,C&c,int at,bool toggle,bool notify){if(at<0||at>=(int)c.items.size())return;auto old=c.selected;
  if(!listMulti(c))select(c,at);else {c.sel=at;if(toggle){if(c.selected.count(at))c.selected.erase(at);else c.selected.insert(at);}}
  listEnsure(d,c);if(notify&&old!=c.selected)cmd(d,c,1);
 }
 void listActivate(D&d,C&c){if(c.sel<0||c.sel>=(int)c.items.size())return;if(listMulti(c)&&!c.selected.count(c.sel)){c.selected.insert(c.sel);cmd(d,c,1);}cmd(d,c,2);}
 bool listKey(D&d,C&c,wint_t k,bool special){if(c.kind!="LIST")return false;bool enter=(!special&&(k==10||k==13))||(special&&k==KEY_ENTER);
  if(enter&&sub(d,c.id,"2")&&c.sel>=0){listActivate(d,c);return true;}
  if(c.items.empty())return false;
  if(!special&&k==' '&&listMulti(c)){listSet(d,c,max(0,c.sel),true,true);return true;}
  if(special){int at=c.sel,h=max(1,controlBox(d,c,layout(d)).h);switch(k){case KEY_UP:case KEY_LEFT:--at;break;case KEY_DOWN:case KEY_RIGHT:++at;break;case KEY_HOME:at=0;break;case KEY_END:at=c.items.size()-1;break;case KEY_PPAGE:at-=h;break;case KEY_NPAGE:at+=h;break;default:return false;}listSet(d,c,bound(at,0,c.items.size()-1),false,true);return true;}
  if(!special&&k>=32&&k<127&&!has(c.opts,"KEYINPUT")){for(int z=1;z<=(int)c.items.size();z++){int at=(c.sel+z)%c.items.size();if(!c.items[at].empty()&&toupper((unsigned char)c.items[at][0])==toupper((unsigned char)k)){listSet(d,c,at,false,true);return true;}}}
  return false;
 }
 void listMouse(D&d,C&c,int at,bool dbl){if(at<0||at>=(int)c.items.size())return;
  if(dbl&&sub(d,c.id,"2")){if(!listMulti(c))listSet(d,c,at,false,true);else c.sel=at;listActivate(d,c);lastClickId=0;}
  else {listSet(d,c,at,listMulti(c),true);}
 }
 void listInserted(C&c,int at){set<int> next;for(int i:c.selected)next.insert(i>=at?i+1:i);c.selected=move(next);if(c.sel>=at)++c.sel;if(c.top>at)++c.top;}
 void listRemoved(D&d,C&c,int at){set<int> next;for(int i:c.selected)if(i!=at)next.insert(i>at?i-1:i);c.selected=move(next);if(c.sel>at)--c.sel;else if(c.sel==at)c.sel=listMulti(c)&&!c.selected.empty()?*c.selected.begin():-1;if(c.top>at)--c.top;c.top=bound(c.top,0,max(0,(int)c.items.size()-1));if(lastClickOwner==d.key&&lastClickId==c.id)lastClickId=0;}
 S listMsg(D&d,C&c,int n,N w,N l){switch(n){
  case 0x182:if(w<0||w>=(N)c.items.size())return "-1";c.items.erase(c.items.begin()+w);listRemoved(d,c,w);return str(c.items.size());
  case 0x184:c.items.clear();select(c,-1);c.top=0;if(lastClickOwner==d.key&&lastClickId==c.id)lastClickId=0;return "0";
  case 0x185:if(!listMulti(c)){if(w&&l>=0&&l<(N)c.items.size())select(c,l);else if(!w&&(l<0||l==c.sel))select(c,-1);return "0";}
   if(l<0){c.selected.clear();if(w)for(int i=0;i<(int)c.items.size();i++)c.selected.insert(i);if(!w)c.sel=-1;else if(c.sel<0&&!c.items.empty())c.sel=0;}
   else if(l<(N)c.items.size()){if(w){c.selected.insert(l);c.sel=l;listEnsure(d,c);}else {c.selected.erase(l);if(c.sel==l)c.sel=c.selected.empty()?-1:*c.selected.begin();}}
   return "0";
  case 0x186:select(c,w>=0&&w<(N)c.items.size()?(int)w:-1);listEnsure(d,c);return str(c.sel);
  case 0x187:return str(c.selected.count(w));
  case 0x188:return str(c.sel);
  case 0x18b:return str(c.items.size());
  case 0x190:return str(c.selected.size());
  case 0x18e:return str(c.top);
  case 0x193:return str(c.extent);
  case 0x194:case 0x195:c.extent=bound(w,0,INT_MAX);return "0";
  case 0x197:if(w<0||w>=(N)c.items.size())return "-1";c.top=(int)w;return "0";
  case 0x19b:{if(!listMulti(c))return "-1";N first=l&65535,last=(l>>16)&65535;if(first>last||last>=(N)c.items.size())return "-1";for(N i=first;i<=last;++i){if(w)c.selected.insert(i);else c.selected.erase(i);}if(c.sel<0&&!c.selected.empty())c.sel=*c.selected.begin();if(c.sel>=0&&!c.selected.count(c.sel))c.sel=c.selected.empty()?-1:*c.selected.begin();return "0";}
  case 0x1a1:return "16";
  }return "";}
