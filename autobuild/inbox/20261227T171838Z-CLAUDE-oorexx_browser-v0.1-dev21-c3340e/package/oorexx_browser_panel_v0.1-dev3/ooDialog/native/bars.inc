// Status and toolbar models, matching the shared WASM wire contract.
 S words(const set<S>& v){S out;for(auto &s:v){if(!out.empty())out+=' ';out+=s;}return out;}
 set<S> wordset(S s){set<S> out;for(auto &w:split(upper(s),' '))if(!w.empty())out.insert(w);return out;}
 S statusOp(D&d,C&c,S n,S a,S b){
  N i=num(a);auto p=i>=0&&i<(N)c.parts.size()?&c.parts[i]:nullptr;
  if(n=="setParts"){vector<StatusPart> v;for(auto &s:split(a,' ')){if(s.empty())return "0";size_t end=0;N edge;try{edge=stoll(s,&end);}catch(...){return "0";}if(end!=s.size()||edge<INT_MIN||edge>INT_MAX||v.size()>=256)return "0";auto old=v.size()<c.parts.size()?c.parts[v.size()]:StatusPart{};old.edge=edge;v.push_back(old);}c.parts=move(v);return "1";}
  if(n=="parts"){S s;for(auto &q:c.parts){if(!s.empty())s+=' ';s+=str(q.edge);}return s;}
  if(n=="simple"){bool old=c.simple;c.simple=a=="1";if(old!=c.simple)note(d,c,"SIMPLEMODECHANGE");return "1";}
  if(n=="isSimple")return str(c.simple);
  if(n=="has")return str(p||i==255);
  if(n=="setText"&&(i==255||(c.simple&&a.empty()))){c.simpleText=b;return "1";}
  if(n=="text"&&i==255)return c.simpleText;
  if(n=="minHeight"){c.barHeight=bound(i,1,10000);return "1";}
  if(n=="bk"){S old=c.barColor;c.barColor=a;return old;}
  if(!p)return n=="setText"||n=="setTip"||n=="icon"?"0":"";
  if(n=="setText"){p->text=b;return "1";}if(n=="text")return p->text;
  if(n=="setTip"){p->tip=b;return "1";}if(n=="tip")return p->tip;
  if(n=="icon"){p->icon=b;return "1";}
  if(n=="rect"&&!c.simple){int left=0;for(N j=0;j<i;j++)if(c.parts[j].edge>=0)left=bound(c.parts[j].edge,left,d.w);int right=p->edge<0?d.w:bound(p->edge,left,d.w);return rect(left,0,right-left,max(16,c.barHeight));}
  return "";
 }
 bool tbActive(const ToolButton& b){return !b.style.count("SEP")&&!b.state.count("HIDDEN")&&b.state.count("ENABLED");}
 int tbFind(C&c,N id){for(int i=0;i<(int)c.buttons.size();++i)if(c.buttons[i].cmd==id&&!c.buttons[i].style.count("SEP"))return i;return -1;}
 int tbNext(C&c,int at,int dir){int n=c.buttons.size();for(int k=0;k<n;++k){at=(at+dir+n)%n;if(tbActive(c.buttons[at]))return at;}return -1;}
 S tbDescribe(const ToolButton& b){return str(b.cmd)+FS+b.text+FS+words(b.style)+FS+words(b.state)+FS+str(b.image);}
 S toolbarOp(C&c,S n,S a,S b,S z){
  N i=num(a);int at=tbFind(c,i);auto p=at<0?nullptr:&c.buttons[at];
  if(n=="insert"){auto v=split(b,FS);if(v.size()!=5)return "0";ToolButton t{num(v[0]),v[1],wordset(v[2].empty()?"BUTTON":v[2]),wordset(v[3]),v[4].empty()?-1:num(v[4])};int j=i<0||i>(N)c.buttons.size()?c.buttons.size():i;c.buttons.insert(c.buttons.begin()+j,move(t));if(c.barSel>=j)++c.barSel;return "1";}
  if(n=="delete"){if(i<0||i>=(N)c.buttons.size())return "0";c.buttons.erase(c.buttons.begin()+i);if(c.barSel==i)c.barSel=-1;else if(c.barSel>i)--c.barSel;return "1";}
  if(n=="count")return str(c.buttons.size());
  if(n=="indexOf")return str(at);
  if(n=="get")return i>=0&&i<(N)c.buttons.size()?tbDescribe(c.buttons[i]):"";
  if(n=="byCmd")return p?tbDescribe(*p):"";
  if(n=="height")return "16";
  if(n=="has")return str(p&&p->state.count(upper(b)));
  if(!p)return n=="setText"||n=="setState"||n=="setImage"?"0":"";
  if(n=="setText"){p->text=b;return "1";}
  if(n=="setImage"){p->image=num(b);return "1";}
  if(n=="setState"){if(z=="1")p->state.insert(upper(b));else p->state.erase(upper(b));return "1";}
  return "";
 }
 void tbActivate(D&d,C&c,int at){
  if(at<0||at>=(int)c.buttons.size()||!tbActive(c.buttons[at]))return;
  auto &b=c.buttons[at];
  if(b.style.count("CHECKGROUP")){int lo=at,hi=at;while(lo>0&&c.buttons[lo-1].style.count("CHECKGROUP"))--lo;while(hi+1<(int)c.buttons.size()&&c.buttons[hi+1].style.count("CHECKGROUP"))++hi;for(int j=lo;j<=hi;++j)c.buttons[j].state.erase("CHECKED");b.state.insert("CHECKED");}
  else if(b.style.count("CHECK")){if(!b.state.erase("CHECKED"))b.state.insert("CHECKED");}
  event(d,"CMD",b.cmd,"0");dirty=true;
 }
 S tbLabel(ToolButton&b){if(b.style.count("SEP"))return "|";return (b.state.count("CHECKED")||b.state.count("PRESSED")?"[*":"[")+(b.text.empty()?str(b.cmd):label(b.text))+"]";}
 void tbEnsure(C&c){if(c.barSel<0||c.barSel>=(int)c.buttons.size()||!tbActive(c.buttons[c.barSel]))c.barSel=tbNext(c,-1,1);}
 vector<pair<int,int>> tbPositions(C&c,int w){
  tbEnsure(c);int start=0,used=0;
  if(c.barSel>=0){for(int i=0;i<=c.barSel;++i)if(!c.buttons[i].state.count("HIDDEN"))used+=tbLabel(c.buttons[i]).size();while(used>w&&start<c.barSel){if(!c.buttons[start].state.count("HIDDEN"))used-=tbLabel(c.buttons[start]).size();++start;}}
  vector<pair<int,int>> v;int x=0;for(int i=start;i<(int)c.buttons.size()&&x<w;++i){if(c.buttons[i].state.count("HIDDEN"))continue;v.push_back({i,x});x+=tbLabel(c.buttons[i]).size();}return v;
 }
 void drawToolbar(C&c,int x,int y,int w,bool focused){for(auto [i,p]:tbPositions(c,w)){auto &b=c.buttons[i];put(y,x+p,w-p,tbLabel(b),!tbActive(b)?A_DIM:focused&&i==c.barSel?A_REVERSE:0);}}
 void drawStatus(C&c,int x,int y,int w,int logicalWidth){
  unsigned attr=c.barColor.empty()&&c.bg.empty()?A_REVERSE:0;
  if(c.simple){put(y,x,w,c.simpleText,attr);return;}
  int left=0;for(auto &p:c.parts){int right=p.edge<0?w:bound((N)p.edge*w/max(1,logicalWidth),left,w);if(right>left){put(y,x+left,right-left,S(right-left,' '),attr);put(y,x+left,right-left,p.text,attr);if(right<w)put(y,x+right-1,1,"|",attr);}left=right;}
 }
 bool toolbarKey(D&d,C&c,wint_t k,bool special){
  if(c.kind!="TOOLBAR")return false;
  tbEnsure(c);
  if(special&&(k==KEY_LEFT||k==KEY_RIGHT)){c.barSel=tbNext(c,c.barSel,k==KEY_LEFT?-1:1);return true;}
  if((!special&&(k==' '||k==10||k==13))||(special&&k==KEY_ENTER)){tbActivate(d,c,c.barSel);return true;}
  return false;
 }
 bool toolbarMouse(D&d,C&c,int x,int w){if(c.kind!="TOOLBAR")return false;for(auto [i,p]:tbPositions(c,w))if(x>=p&&x<p+(int)tbLabel(c.buttons[i]).size()){if(tbActive(c.buttons[i])){c.barSel=i;tbActivate(d,c,i);}break;}return true;}
