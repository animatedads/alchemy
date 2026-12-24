// Flat JSON objects used by rbJson (strings and integral numeric values).
// The only escapes emitted by ttJson are backslash, quote, newline and tab.
 bool rbParse(const S&s,map<S,S>&out){
  size_t p=0;auto ws=[&]{while(p<s.size()&&isspace((unsigned char)s[p]))++p;};
  auto take=[&](char ch){ws();if(p==s.size()||s[p]!=ch)return false;++p;return true;};
  auto quoted=[&](S&v){if(!take('"'))return false;while(p<s.size()){char c=s[p++];if(c=='"')return true;if((unsigned char)c<32)return false;if(c=='\\'){if(p==s.size())return false;c=s[p++];switch(c){case 'n':c='\n';break;case 'r':c='\r';break;case 't':c='\t';break;case 'b':c='\b';break;case 'f':c='\f';break;case '/':case '"':case '\\':break;default:return false;}}v+=c;}return false;};
  if(!take('{'))return false;
  if(take('}')){ws();return p==s.size();}
  while(p<s.size()){S k,v;if(!quoted(k)||!take(':'))return false;ws();if(p<s.size()&&s[p]=='"'){if(!quoted(v))return false;}else{auto start=p;if(p<s.size()&&s[p]=='-')++p;auto dig=p;while(p<s.size()&&isdigit((unsigned char)s[p]))++p;if(dig==p)return false;v=s.substr(start,p-start);}
   if(!out.emplace(k,v).second)return false;
   if(take('}')){ws();return p==s.size();}if(!take(','))return false;
  }return false;
 }
 S rbQuote(const S&s){S out="\"";for(unsigned char c:s){switch(c){case '"':out+="\\\"";break;case '\\':out+="\\\\";break;case '\n':out+="\\n";break;case '\r':out+="\\r";break;case '\t':out+="\\t";break;default:if(c>=32)out+=c;else{const char*h="0123456789abcdef";out+="\\u00";out+=h[c>>4];out+=h[c&15];}}}return out+"\"";}
 S rbDescribe(const Band&b){return "{\"id\":"+str(b.id)+",\"text\":"+rbQuote(b.text)+",\"style\":"+rbQuote(words(b.style))+",\"child\":"+str(b.child)+",\"cx\":"+str(b.cx)+",\"fg\":"+rbQuote(b.fg)+",\"bg\":"+rbQuote(b.bg)+"}";}
 pair<C*,int> rbOwner(D&d,int id){if(id>0)for(auto &c:d.controls)if(c.kind=="REBAR")for(int i=0;i<(int)c.bands.size();++i)if(c.bands[i].child==id)return {&c,i};return {nullptr,-1};}
 bool visible(D&d,C&c){if(!c.visible)return false;auto [bar,i]=rbOwner(d,c.id);return !bar||(bar->visible&&!bar->bands[i].style.count("HIDDEN"));}
 bool rbApply(D&d,C&c,int at,Band&band,const S&json){
  map<S,S> m;if(!rbParse(json,m))return false;
  for(auto &[k,v]:m){if(k=="id"||k=="child"||k=="cx"){size_t end=0;N n;try{n=stoll(v,&end);}catch(...){return false;}if(end!=v.size()||n<0||n>INT_MAX)return false;if(k=="id")band.id=n;else if(k=="child")band.child=n;else band.cx=n;}
   else if(k=="text")band.text=v;else if(k=="style")band.style=wordset(v);else if(k=="fg")band.fg=v;else if(k=="bg")band.bg=v;}
  if(band.child){auto child=ctl(d,band.child);if(!child||child==&c||child->kind=="REBAR"||child->kind=="STATUSBAR")return false;auto [bar,i]=rbOwner(d,band.child);if(bar&&(bar!=&c||i!=at))return false;}
  return true;
 }
 struct BandBox{int index,x,y,w,h;};
 // Fixed-size bands consume their pixel width; remaining width is shared among
 // flexible bands. BREAK is a new row, with a 32 virtual-pixel row height.
 vector<BandBox> rbBoxes(C&c,int width,int rowHeight,double sx=1){
  vector<BandBox> out;vector<int> row;int y=0;
  auto flush=[&]{if(row.empty())return;int fixed=0,flex=0;for(int i:row){if(c.bands[i].cx>0)fixed+=min(width,(int)min((double)width,c.bands[i].cx*sx));else ++flex;}int remain=max(0,width-fixed),x=0;
   for(int i:row){auto &b=c.bands[i];int w=b.cx>0?(int)min((double)width,b.cx*sx):flex?remain/flex:0;if(b.cx==0){remain-=w;--flex;}w=min(w,max(0,width-x));out.push_back({i,x,y,w,rowHeight});x+=w;}row.clear();y+=rowHeight;};
  for(int i=0;i<(int)c.bands.size();++i){auto &b=c.bands[i];if(b.style.count("HIDDEN"))continue;if(b.style.count("BREAK"))flush();row.push_back(i);}flush();return out;
 }
 S rbCaption(Band&b){return (b.style.count("NOGRIPPER")?S(""):S("|"))+(b.style.count("HIDETITLE")||b.text.empty()?S(""):b.text+" ");}
 int rbRows(C&c){auto b=rbBoxes(c,1,1);return b.empty()?0:b.back().y+1;}
 int rbPrefix(Band&b,int width){return min(width,(int)rbCaption(b).size());}
 void rbRelease(D&d,const Band&b){if(b.child)if(auto q=ctl(d,b.child))q->visible=false;}
 S rebarOp(D&d,C&c,S n,S a,S b){
  N i=num(a);auto p=i>=0&&i<(N)c.bands.size()?&c.bands[i]:nullptr;
  if(n=="insert"){Band v;if(c.bands.size()>=1024||!rbApply(d,c,-1,v,b))return "0";int at=i<0||i>(N)c.bands.size()?c.bands.size():i;c.bands.insert(c.bands.begin()+at,v);if(auto q=v.child?ctl(d,v.child):nullptr)q->visible=true;return "1";}
  if(n=="count")return str(c.bands.size());
  if(n=="indexOf"){for(int j=0;j<(int)c.bands.size();++j)if(c.bands[j].id==i)return str(j);return "-1";}
  if(n=="height")return str(max(24,32*rbRows(c)));
  if(n=="rows")return str(rbRows(c));
  if(n=="colors"){if(!a.empty())c.barColor=a;if(!b.empty())c.barFg=b;return "1";}
  if(n=="hit"){N y=num(b);for(auto q:rbBoxes(c,d.w,32))if(i>=q.x&&i<q.x+q.w&&y>=q.y&&y<q.y+q.h){auto &band=c.bands[q.index];N dx=i-q.x;int grip=band.style.count("NOGRIPPER")?0:8;int cap=band.style.count("HIDETITLE")||band.text.empty()?0:(band.text.size()+1)*8;return str(q.index)+" "+(dx<grip?"GRABBER":dx<grip+cap?"CAPTION":"CLIENT");}return "-1 NOWHERE";}
  if(!p)return n=="get"||n=="rect"?"":"0";
  if(n=="get")return rbDescribe(*p);
  if(n=="set"){Band v=*p;if(!rbApply(d,c,i,v,b))return "0";if(v.child!=p->child)rbRelease(d,*p);*p=v;if(auto q=v.child?ctl(d,v.child):nullptr)q->visible=true;return "1";}
  if(n=="del"){rbRelease(d,*p);c.bands.erase(c.bands.begin()+i);return "1";}
  if(n=="move"){N to=num(b);if(to<0||to>=(N)c.bands.size())return "0";Band v=*p;c.bands.erase(c.bands.begin()+i);c.bands.insert(c.bands.begin()+to,v);return "1";}
  if(n=="show"){if(b=="1")p->style.erase("HIDDEN");else p->style.insert("HIDDEN");return "1";}
  if(n=="rect"){for(auto q:rbBoxes(c,d.w,32))if(q.index==i)return rect(q.x,q.y,q.w,q.h);return "";}
  return "";
 }
 int rbRowCells(Layout l){return max(1,(int)(32*l.sy));}
 void drawRebar(C&c,Layout l,int x,int y,int w,int h){for(auto q:rbBoxes(c,w,rbRowCells(l),l.sx))if(q.y<h){auto &b=c.bands[q.index];int oldF=paintFg,oldB=paintBg;int colF=rgbCss(b.fg),colB=rgbCss(b.bg);if(colF>=0)paintFg=colF;if(colB>=0){paintBg=colB;for(int j=0;j<min(q.h,h-q.y);++j)put(y+q.y+j,x+q.x,q.w,S(q.w,' '));}put(y+q.y,x+q.x,q.w,rbCaption(b),A_DIM);paintFg=oldF;paintBg=oldB;}}
