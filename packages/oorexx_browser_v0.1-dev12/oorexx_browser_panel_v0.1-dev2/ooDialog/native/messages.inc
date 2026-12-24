// Additional shared v0.42.1 renderer messages; zero-based native indexes.
 void undoSave(C&c){c.undoText=c.text;c.undoCaret=c.caret;c.undoAnchor=c.anchor;c.canUndo=true;}
 void endTyping(C&c){c.typing=false;}
 int visibleRows(D&d,C&c){auto b=controlBox(d,c,layout(d));return max(1,b.h-(c.kind=="LISTVIEW"&&!c.columns.empty()?1:0));}
 void sortTree(C&c,N root,bool recursive){
  vector<N> todo{root};while(!todo.empty()){N id=todo.back();todo.pop_back();if(id&&!c.nodes.count(id))continue;auto &v=id?c.nodes.at(id).kids:c.roots;
   stable_sort(v.begin(),v.end(),[&](N a,N b){return upper(c.nodes.at(a).text)<upper(c.nodes.at(b).text);});if(recursive)todo.insert(todo.end(),v.begin(),v.end());}
 }
 S extraMessage(D&d,C&c,int n,N w,N l){
  if(n==0x2005){bool was=c.unicode;c.unicode=w!=0;return str(was);}if(n==0x2006)return str(c.unicode);
  if(n==0x2007){int was=c.ccVersion;c.ccVersion=bound(w,0,INT_MAX);return str(was);}if(n==0x2008)return str(c.ccVersion);
  if(c.kind=="EDIT"){switch(n){
   case 0xc6:return str(c.canUndo);
   case 0xc7:if(!c.canUndo||c.read)return "0";swap(c.text,c.undoText);swap(c.caret,c.undoCaret);swap(c.anchor,c.undoAnchor);c.typing=false;c.modified=true;cmd(d,c,0x400);cmd(d,c,0x300);return "1";
   case 0x301:case 0x300:clipboard=c.text.substr(min(c.caret,c.anchor),max(c.caret,c.anchor)-min(c.caret,c.anchor));if(n==0x300&&!c.read){endTyping(c);edit(d,c,"");}return "0";
   case 0x302:if(!c.read){endTyping(c);edit(d,c,clipboard);}return "0";
   case 0xce:return str(c.editTop);
   case 0xb6:if(has(c.opts,"MULTILINE")){c.editTop=bound((N)c.editTop+l,0,max(0,(int)split(c.text,'\n').size()-1));c.editLeft=bound((N)c.editLeft+w,0,c.text.size());return "1";}return "0";
   case 0xd3:if(w==0xffff){c.marginLeft=c.marginRight=0;}else{if(w&1)c.marginLeft=l&65535;if(w&2)c.marginRight=(l>>16)&65535;}return "0";
   case 0xd4:return str(c.marginLeft+(N)c.marginRight*65536);
  }}
  if(c.kind=="COMBO"){switch(n){case 0x15b:return str(c.top);case 0x15d:return str(c.extent);case 0x15e:c.extent=bound(w,0,INT_MAX);return "0";}}
  if(c.kind=="LIST"){if(n==0x195){c.extent=bound(w,0,INT_MAX);return "0";}if(n==0x19b){if(!has(c.opts,"MULTI")&&!has(c.opts,"EXTENDEDSEL"))return "-1";N first=l&65535,last=(l>>16)&65535;if(first>last||last>=(N)c.items.size())return "-1";for(N i=first;i<=last;++i){if(w)c.selected.insert(i);else c.selected.erase(i);}return "0";}}
  if(c.kind=="DATETIMEPICKER"){if(n==0x1009){c.mcFont=w;return "0";}if(n==0x100a)return str(c.mcFont);}
  if(c.kind=="MONTHCALENDAR"){if(n==0x1015)return has(c.opts,"NOTODAY")?"0":"136";if(n==0x1003)return "1";if(n==0x1004)return str(w==1);if(n==0x1013)return str(c.monthDelta);if(n==0x1014){int old=c.monthDelta;c.monthDelta=bound(w,1,1200);return str(old);}}
  if(c.kind=="TRACKBAR"){switch(n){
   case 0x404:if(l<c.low||l>c.high)return "0";if(l!=c.low&&l!=c.high)c.ticks.insert(l);return "1";
   case 0x403:if(w<0||w>=(N)c.ticks.size())return "-1";return str(*std::next(c.ticks.begin(),w));
   case 0x409:c.ticks.clear();c.tickFreq=0;return "0";
   case 0x414:c.tickFreq=bound(w,0,INT_MAX);return "0";
   case 0x410:return str(c.tickFreq?(c.high-(N)c.low)/c.tickFreq+1:c.ticks.size()+2);
  }}
  if(c.kind=="LISTVIEW"){switch(n){
   case 0x1047:{int old=c.hover;c.hover=bound(l,INT_MIN,INT_MAX);return str(old);}
   case 0x1048:return str(c.hover);
   case 0x1014:c.top=bound((N)c.top+l/16,0,max(0,(int)c.records.size()-1));return "1";
   case 0x1028:return str(visibleRows(d,c));
   case 0x1033:return str(16*65536+8);
  }}
  if(c.kind=="TREEVIEW"){switch(n){
   case 0x1106:return str(c.indent);
   case 0x1107:c.indent=bound(w,1,10000);return "0";
   case 0x1113:if(l==0xffff0000LL||l==-65536)l=0;if(l&&!c.nodes.count(l))return "0";sortTree(c,l,w!=0);return "1";
   case 0x1110:return str(min(visibleRows(d,c),(int)treeRows(c).size()));
  }}
  return "";
 }
