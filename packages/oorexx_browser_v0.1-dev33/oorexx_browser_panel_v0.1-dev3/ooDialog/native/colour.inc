// Terminal colour mapping. Never redefine the user's terminal palette.
// CSS input is the #RRGGBB or rgb(r,g,b) emitted by the shared Rexx layer.
 int rgbCss(const S&s){
  if(s.size()==7&&s[0]=='#'){for(size_t i=1;i<7;++i)if(!isxdigit((unsigned char)s[i]))return -1;return stoi(s.substr(1),nullptr,16);}
  if(s.size()<9||s.substr(0,4)!="rgb("||s.back()!=')')return -1;
  auto v=split(s.substr(4,s.size()-5),',');if(v.size()!=3)return -1;int rgb=0;
  for(auto &x:v){size_t end=0;int z;try{z=stoi(x,&end);}catch(...){return -1;}while(end<x.size()&&isspace((unsigned char)x[end]))++end;if(end!=x.size()||z<0||z>255)return -1;rgb=(rgb<<8)|z;}return rgb;
 }
 S bgrCss(N value){if(value==0xff000000LL)return "";return "rgb("+str(value&255)+","+str((value>>8)&255)+","+str((value>>16)&255)+")";}
 int paletteRgb(int i){
  static const int basic[]={0x000000,0x800000,0x008000,0x808000,0x000080,0x800080,0x008080,0xc0c0c0,0x808080,0xff0000,0x00ff00,0xffff00,0x0000ff,0xff00ff,0x00ffff,0xffffff};
  if(i<16)return basic[i];
  if(i<232){static const int step[]={0,95,135,175,215,255};int z=i-16;return (step[z/36]<<16)|(step[(z/6)%6]<<8)|step[z%6];}
  int v=8+10*(i-232);return v*0x010101;
 }
 int colourIndex(int rgb,int count){
  if(rgb<0||count<=0)return -1;
  // Prefer the standardized 256-colour cube/ramp over user-themed ANSI colours.
  int first=count>=256?16:0,best=first,dist=INT_MAX;
  for(int i=first;i<min(count,256);++i){int p=paletteRgb(i),r=(rgb>>16)-(p>>16),g=((rgb>>8)&255)-((p>>8)&255),b=(rgb&255)-(p&255);int d=r*r+g*g+b*b;if(d<dist){dist=d;best=i;}}
  return best;
 }
 bool colourReady=false,defaultColours=false;
 map<pair<int,int>,short> colourPairs;
 int paintFg=-1,paintBg=-1;unsigned paintFont=0;
 void colourStart(){colourPairs.clear();paintFg=paintBg=-1;paintFont=0;colourReady=has_colors()&&start_color()!=ERR;defaultColours=colourReady&&use_default_colors()!=ERR;}
 void colourReset(){colourPairs.clear();colourReady=defaultColours=false;paintFg=paintBg=-1;paintFont=0;}
 short colourPair(){
  if(!colourReady||(paintFg<0&&paintBg<0))return 0;
  int fg=colourIndex(paintFg,COLORS),bg=colourIndex(paintBg,COLORS);
  if(!defaultColours){if(fg<0)fg=7%COLORS;if(bg<0)bg=0;}
  auto key=make_pair(fg,bg);auto it=colourPairs.find(key);if(it!=colourPairs.end())return it->second;
  // Pair cache is lifetime-bound to the screen; do not recycle live pairs.
  int id=colourPairs.size()+1;if(id>=COLOR_PAIRS||id>SHRT_MAX)return 0;
  if(init_pair((short)id,(short)fg,(short)bg)==ERR)return 0;
  colourPairs[key]=id;return id;
 }
 unsigned fontStyle(const S&style){unsigned a=0;S s=upper(style);if(s.find('B')!=S::npos)a|=A_BOLD;if(s.find('U')!=S::npos)a|=A_UNDERLINE;if(s.find('I')!=S::npos)a|=A_ITALIC;return a;}
 void basePaint(D&d){paintFg=rgbCss(d.fg);paintBg=rgbCss(d.bg);paintFont=d.fontAttr;}
 void controlPaint(D&d,C&c){
  basePaint(d);auto [bar,i]=rbOwner(d,c.id);
  auto merge=[&](const S&fg,const S&bg){int f=rgbCss(fg),b=rgbCss(bg);if(f>=0)paintFg=f;if(b>=0)paintBg=b;};
  if(bar){merge(bar->barFg,bar->barColor);merge(bar->bands[i].fg,bar->bands[i].bg);}
  if(c.kind=="STATUSBAR"||c.kind=="REBAR")merge(c.barFg,c.barColor);
  merge(c.fg,c.bg);paintFont=c.fontSet?c.fontAttr:d.fontAttr;
 }
 S colourOp(D&d,C*c,S n,S a,S b,S z){
  S&fg=c?c->fg:d.fg;S&bg=c?c->bg:d.bg;unsigned&style=c?c->fontAttr:d.fontAttr;
  if(n=="color"){if(!a.empty()&&rgbCss(a)<0)return "0";if(!b.empty()&&rgbCss(b)<0)return "0";if(!a.empty())bg=a;if(!b.empty())fg=b;return "1";}
  if(n=="pointFont"){style=fontStyle(z);if(c)c->fontSet=true;return "1";}
  if(n=="font"){if(!z.empty()){style=upper(z)=="BOLD"||num(z)>=600?A_BOLD:0;if(c)c->fontSet=true;}return "1";}
  return "";
 }
