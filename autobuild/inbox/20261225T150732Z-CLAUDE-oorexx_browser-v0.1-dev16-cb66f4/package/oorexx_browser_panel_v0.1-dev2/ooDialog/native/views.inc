// Included inside Engine. Report-mode list view and hierarchical tree view.
 static S join(const V&v,char sep){S s;for(size_t i=0;i<v.size();i++){if(i)s+=sep;s+=v[i];}return s;}
 static S handles(const vector<N>&v){V a;for(auto n:v)a.push_back(str(n));return join(a,' ');}
 static bool rowOK(const C&c,N i){return i>=0&&i<(N)c.records.size();}
 static bool colOK(const C&c,N i){return i>=0&&i<(N)c.columns.size();}
 void lvSel(D&d,C&c,int i,bool on){if(!rowOK(c,i)||c.records[i].sel==on)return;note(d,c,"CHANGING",str(i));c.records[i].sel=on;note(d,c,"SEL",str(i)+FS+(on?"SELECTED":"UNSELECTED"));}
 void lvFocus(D&d,C&c,int i){if(c.sel==i)return;int old=c.sel;c.sel=i;if(rowOK(c,old))note(d,c,"FOC",str(old)+FS+"UNFOCUSED");if(rowOK(c,i))note(d,c,"FOC",str(i)+FS+"FOCUSED");}
 void lvCheck(D&d,C&c,int i,bool on){if(!rowOK(c,i)||c.records[i].checked==on)return;c.records[i].checked=on;note(d,c,"CHECK",str(i)+FS+(on?"CHECKED":"UNCHECKED"));}
 void lvPick(D&d,C&c,int i){for(int j=0;j<(int)c.records.size();j++)if(j!=i)lvSel(d,c,j,false);lvSel(d,c,i,true);lvFocus(d,c,i);}
 void lvScroll(C&c,int h){c.top=bound(c.top,0,max(0,(int)c.records.size()-h));if(c.sel>=0&&c.sel<c.top)c.top=c.sel;if(c.sel>=c.top+h)c.top=c.sel-h+1;}
 vector<int> columnWidths(C&c,int w){int n=c.columns.size();if(!n)return {max(0,w)};N total=0;for(auto &col:c.columns)total+=max(1,col.width);vector<int> out;N sum=0;int prev=0;for(auto &col:c.columns){sum+=max(1,col.width);int end=sum*w/total;out.push_back(end-prev);prev=end;}return out;}
 void drawListView(C&c,int y,int x,int w,int h,unsigned a){
  int prefix=c.extended.count("CHECKBOXES")?4:2;if(w<=prefix)return;
  bool header=c.view=="REPORT"&&!c.columns.empty()&&h>=2;
  auto widths=columnWidths(c,w-prefix);
  if(header){int px=x+prefix;for(int k=0;k<(int)c.columns.size();k++){int cw=widths[k];if(cw>0){put(y,px,cw,S(cw,' '),A_BOLD|(k==c.column?a:0));put(y,px,max(0,cw-1),c.columns[k].text,A_BOLD|(k==c.column?a:0));}px+=cw;}}
  int lines=max(1,h-(header?1:0));lvScroll(c,lines);
  for(int j=0;j<lines&&rowOK(c,c.top+j);j++){int r=c.top+j,yy=y+j+(header?1:0);auto &row=c.records[r];unsigned attr=row.sel?A_REVERSE:0;if(!c.enabled)attr|=A_DIM;
   S mark=c.extended.count("CHECKBOXES")?(row.checked?"[x] ":"[ ] "):(r==c.sel?"> ":"  ");put(yy,x,prefix,mark,attr);
   int px=x+prefix;for(int k=0;k<(int)widths.size();k++){int cw=widths[k];S val=get(row.cells,k);if(cw>0){put(yy,px,cw,S(cw,' '),attr);if(colOK(c,k)&&upper(c.columns[k].fmt)=="RIGHT"&&val.size()<(size_t)max(0,cw-1))val=S(cw-1-val.size(),' ')+val;put(yy,px,max(0,cw-1),val,attr);if(c.extended.count("GRIDLINES")&&k+1<(int)widths.size())put(yy,px+cw-1,1,"|",attr);}px+=cw;}
  }
 }
 bool lvKey(D&d,C&c,wint_t k,bool special){
  if(special&&(k==KEY_UP||k==KEY_DOWN||k==KEY_HOME||k==KEY_END)){if(c.records.empty())return true;int n=k==KEY_HOME?0:k==KEY_END?(int)c.records.size()-1:bound(c.sel+(k==KEY_UP?-1:1),0,c.records.size()-1);lvPick(d,c,n);return true;}
  if(special&&(k==KEY_LEFT||k==KEY_RIGHT)){if(!c.columns.empty())c.column=bound(c.column+(k==KEY_LEFT?-1:1),0,c.columns.size()-1);return true;}
  if(!special&&k==' '&&c.extended.count("CHECKBOXES")&&rowOK(c,c.sel)){lvCheck(d,c,c.sel,!c.records[c.sel].checked);return true;}
  if(!special&&(k=='c'||k=='C')&&colOK(c,c.column)){note(d,c,"COLUMNCLICK",str(c.column));return true;}
  return false;
 }
 S lvOp(D&d,C&c,S n,S a,S b,S z){
  N i=num(a),j=num(b);bool row=rowOK(c,i),col=colOK(c,i);
  if(n=="insCol"){V v=split(b,FS);int at=i<0||i>(N)c.columns.size()?c.columns.size():i;c.columns.insert(c.columns.begin()+at,{get(v,0),get(v,2).empty()?"left":get(v,2),bound(num(get(v,1)),0,100000)});for(auto&r:c.records)if(at<(int)r.cells.size())r.cells.insert(r.cells.begin()+at,"");return str(at);}
  if(n=="delCol"){if(!col)return "0";c.columns.erase(c.columns.begin()+i);for(auto&r:c.records)if(i<(N)r.cells.size())r.cells.erase(r.cells.begin()+i);c.column=bound(c.column,0,max(0,(int)c.columns.size()-1));return "1";}
  if(n=="colCount")return str(c.columns.size());
  if(n=="count")return str(c.records.size());
  if(n=="colInfo"){if(!col)return "";auto&q=c.columns[i];return q.text+FS+str(q.width)+FS+q.fmt;}
  if(n=="setColWidth"){if(!col)return "0";c.columns[i].width=bound(j,0,100000);return "1";}
  if(n=="setCol"){if(!col)return "0";auto v=split(b,FS);auto&q=c.columns[i];if(!get(v,0).empty()||get(v,3)=="1")q.text=get(v,0);if(!get(v,1).empty())q.width=bound(num(get(v,1)),0,100000);if(!get(v,2).empty())q.fmt=get(v,2);return "1";}
  if(n=="insRow"){int at=i<0||i>(N)c.records.size()?c.records.size():i;c.records.insert(c.records.begin()+at,{split(b,FS),++c.uid});if(c.sel>=at)c.sel++;note(d,c,"INSERTED",str(at));return z=="U"?str(at)+" "+str(c.uid):str(at);}
  if(n=="setCell"){if(!row||j<0||j>65535)return "0";auto&cells=c.records[i].cells;if(j>=(N)cells.size())cells.resize(j+1);cells[j]=z;return "1";}
  if(n=="cell")return row&&j>=0?get(c.records[i].cells,j):"";
  if(n=="row")return row?join(c.records[i].cells,FS):"";
  if(n=="uid")return row?str(c.records[i].uid):"0";
  if(n=="uids"){vector<N> ids;for(auto&r:c.records)ids.push_back(r.uid);return handles(ids);}
  if(n=="del"){if(!row)return "0";note(d,c,"DELETE",str(i));c.records.erase(c.records.begin()+i);if(c.sel==i)c.sel=-1;else if(c.sel>i)c.sel--;return "1";}
  if(n=="clear"){note(d,c,"DELETEALL");c.records.clear();c.sel=-1;c.top=0;return "1";}
  if(n=="next"){int dir=has(b,"PREV")?-1:1;for(N k=i+dir;rowOK(c,k);k+=dir){if(has(b,"SELECTED")&&!c.records[k].sel)continue;if(has(b,"FOCUSED")&&c.sel!=k)continue;return str(k);}return "-1";}
  if(n=="state"){if(!row)return "0";if(b=="SELECT"){if(has(c.opts,"SINGLESEL"))for(int k=0;k<(int)c.records.size();k++)if(k!=i)lvSel(d,c,k,false);lvSel(d,c,i,true);}else if(b=="DESELECT")lvSel(d,c,i,false);else lvFocus(d,c,i);return "1";}
  if(n=="itemState"){if(!row)return "";V flags;if(c.records[i].sel)flags.push_back("SELECTED");if(c.sel==i)flags.push_back("FOCUSED");return join(flags,' ');}
  if(n=="deselAll"){for(int k=0;k<(int)c.records.size();k++)lvSel(d,c,k,false);return "1";}
  if(n=="check"){for(int k=0;k<(int)c.records.size();k++)if(i<0||i==k)lvCheck(d,c,k,b=="1");return "1";}
  if(n=="isChecked")return str(row&&c.records[i].checked);
  if(n=="ex"){if(a=="GET"){V v(c.extended.begin(),c.extended.end());return join(v,' ');}for(auto&s:split(b,' '))if(!s.empty()){if(a=="ADD")c.extended.insert(s);else c.extended.erase(s);}return "1";}
  if(n=="find"){int size=c.records.size();for(int k=1;k<=size;k++){N p=j+k;if(p>=size){if(!has(z,"W"))break;p%=size;}if(p<0)continue;S t=upper(get(c.records[p].cells,0)),q=upper(a);if(has(z,"P")?t.compare(0,q.size(),q)==0:t==q)return str(p);}return "-1";}
  if(n=="view"){if(a.empty())return c.view;if(a!="REPORT")return "0";c.view=a;return "1";}
  if(n=="order"){N focus=rowOK(c,c.sel)?c.records[c.sel].uid:0;vector<LVRow> out;set<N> used;for(auto&s:split(a,' ')){N id=num(s);auto p=find_if(c.records.begin(),c.records.end(),[&](auto&r){return r.uid==id;});if(p!=c.records.end()&&used.insert(id).second)out.push_back(*p);}for(auto&r:c.records)if(used.insert(r.uid).second)out.push_back(r);c.records=move(out);c.sel=-1;for(int k=0;k<(int)c.records.size();k++)if(c.records[k].uid==focus)c.sel=k;return "1";}
  return "";
 }
 vector<pair<N,int>> treeRows(C&c,bool visible=true){vector<pair<N,int>> out,stack;for(auto i=c.roots.rbegin();i!=c.roots.rend();++i)stack.push_back({*i,0});while(!stack.empty()){auto v=stack.back();stack.pop_back();auto p=c.nodes.find(v.first);if(p==c.nodes.end())continue;out.push_back(v);if(!visible||p->second.open)for(auto i=p->second.kids.rbegin();i!=p->second.kids.rend();++i)stack.push_back({*i,v.second+1});}return out;}
 void tvSelect(D&d,C&c,N id,S action){if(c.treeSel==id)return;N old=c.treeSel;S e=str(old)+FS+str(id)+FS+action;note(d,c,"SELCHANGING",e);c.treeSel=id;note(d,c,"SELCHANGED",e);}
 bool tvOpen(D&d,C&c,N id,S how){auto p=c.nodes.find(id);if(p==c.nodes.end())return false;bool open=how=="TOGGLE"?!p->second.open:how=="EXPAND";if(open==p->second.open)return true;S e=str(id)+FS+(open?"EXPANDED":"COLLAPSED");note(d,c,"EXPANDING",e);p->second.open=open;note(d,c,"EXPANDED",e);return true;}
 void drawTree(C&c,int y,int x,int w,int h,unsigned a){auto v=treeRows(c);int sel=-1;for(int i=0;i<(int)v.size();i++)if(v[i].first==c.treeSel)sel=i;c.top=bound(c.top,0,max(0,(int)v.size()-h));if(sel>=0&&sel<c.top)c.top=sel;if(sel>=c.top+h)c.top=sel-h+1;for(int j=0;j<h&&j+c.top<(int)v.size();j++){auto [id,depth]=v[j+c.top];auto &nd=c.nodes.at(id);S s=S(min(w/2,depth*max(1,c.indent/8)),' ')+(nd.kids.empty()?"  ":nd.open?"- ":"+ ")+nd.text;unsigned attr=(id==c.treeSel?A_REVERSE:0)|(nd.bold?A_BOLD:0)|(!c.enabled?A_DIM:0);put(y+j,x,w,s,attr);}(void)a;}
 bool tvKey(D&d,C&c,wint_t k,bool special){if(!special||!has("258 259 260 261 262 360",str(k)))return false;auto v=treeRows(c);if(v.empty())return true;int p=-1;for(int i=0;i<(int)v.size();i++)if(v[i].first==c.treeSel)p=i;if(p<0){tvSelect(d,c,v[0].first,"KEYBOARD");return true;}auto&nd=c.nodes.at(c.treeSel);if(k==KEY_RIGHT){if(!nd.open&&!nd.kids.empty())tvOpen(d,c,c.treeSel,"EXPAND");else if(!nd.kids.empty())tvSelect(d,c,nd.kids.front(),"KEYBOARD");}else if(k==KEY_LEFT){if(nd.open&&!nd.kids.empty())tvOpen(d,c,c.treeSel,"COLLAPSE");else if(nd.parent)tvSelect(d,c,nd.parent,"KEYBOARD");}else {int next=k==KEY_HOME?0:k==KEY_END?(int)v.size()-1:bound(p+(k==KEY_UP?-1:1),0,v.size()-1);tvSelect(d,c,v[next].first,"KEYBOARD");}return true;}
 S tvOp(D&d,C&c,S n,S a,S b,S z){
  N id=num(a);auto p=c.nodes.find(id);bool ok=p!=c.nodes.end();auto listFor=[&](N parent)->vector<N>&{return parent?c.nodes.at(parent).kids:c.roots;};
  if(n=="ins"){if(id&&!ok)return "0";V v=split(z,FS);S text=get(v,0),opts=get(v,1);N next=++c.uid;auto&list=listFor(id);auto pos=list.end();if(b=="FIRST")pos=list.begin();else if(b=="SORT")pos=find_if(list.begin(),list.end(),[&](N q){return upper(c.nodes.at(q).text)>upper(text);});else if(b!="LAST"&&!b.empty()){auto it=find(list.begin(),list.end(),num(b));if(it!=list.end())pos=it+1;}list.insert(pos,next);c.nodes.emplace(next,TVNode{text,id,{},has(opts,"EXPANDED"),has(opts,"BOLD")});return str(next);}
  if(n=="del"){if(!ok)return "0";auto&list=listFor(p->second.parent);list.erase(remove(list.begin(),list.end(),id),list.end());vector<N> stack{id},all;while(!stack.empty()){N h=stack.back();stack.pop_back();auto q=c.nodes.find(h);if(q==c.nodes.end())continue;all.push_back(h);stack.insert(stack.end(),q->second.kids.begin(),q->second.kids.end());}for(auto it=all.rbegin();it!=all.rend();++it){note(d,c,"DELETE",str(*it));if(c.treeSel==*it)c.treeSel=0;c.nodes.erase(*it);}return "1";}
  if(n=="clear"){auto all=treeRows(c,false);for(auto it=all.rbegin();it!=all.rend();++it)note(d,c,"DELETE",str(it->first));c.nodes.clear();c.roots.clear();c.treeSel=0;c.top=0;return "1";}
  if(n=="expand")return str(tvOpen(d,c,id,b));
  if(n=="select"||n=="top"){if(id&&!ok)return "0";if(n=="top"&&!ok)return "0";for(N h=ok?p->second.parent:0;h;h=c.nodes.at(h).parent)c.nodes.at(h).open=true;if(n=="select")tvSelect(d,c,id,"UNKNOWN");else{auto v=treeRows(c);for(int k=0;k<(int)v.size();k++)if(v[k].first==id)c.top=k;}return "1";}
  if(n=="special"){if(a=="ROOT")return c.roots.empty()?"0":str(c.roots.front());if(a=="SELECTED")return str(c.treeSel);if(a=="FIRSTVISIBLE"){auto v=treeRows(c);return c.top>=0&&c.top<(int)v.size()?str(v[c.top].first):"0";}return "0";}
  if(n=="text")return ok?p->second.text:"";
  if(n=="info"){if(!ok)return "";auto&nd=p->second;V flags;if(nd.open)flags.push_back("EXPANDED");if(nd.bold)flags.push_back("BOLD");if(id==c.treeSel)flags.push_back("SELECTED");return nd.text+FS+str(nd.kids.size())+FS+join(flags,' ');}
  if(n=="kids")return id&&!ok?"":handles(listFor(id));
  if(n=="rel"){if(!ok)return "0";auto&nd=p->second;if(b=="CHILD")return nd.kids.empty()?"0":str(nd.kids.front());if(b=="PARENT")return str(nd.parent);vector<N> v;if(b.find("VISIBLE")!=S::npos){for(auto q:treeRows(c))v.push_back(q.first);}else v=listFor(nd.parent);auto it=find(v.begin(),v.end(),id);if(it==v.end())return "0";if(b.rfind("NEXT",0)==0)return it+1==v.end()?"0":str(*(it+1));return it==v.begin()?"0":str(*(it-1));}
  if(n=="find"){bool go=num(b)==0;for(auto q:treeRows(c,false)){if(!go){if(q.first==num(b))go=true;continue;}S t=upper(c.nodes.at(q.first).text),target=upper(a);if(z=="1"?t.compare(0,target.size(),target)==0:t==target)return str(q.first);}return "0";}
  if(n=="modify"){if(!ok)return "0";auto v=split(b,FS);auto&nd=p->second;if(has(get(v,0),"T"))nd.text=get(v,1);if(has(get(v,0),"O")){S opts=get(v,2);if(has(opts,"BOLD"))nd.bold=true;if(has(opts,"NOTBOLD"))nd.bold=false;if(has(opts,"EXPANDED"))nd.open=true;if(has(opts,"NOTEXPANDED"))nd.open=false;}return "1";}
  if(n=="order"){if(id&&!ok)return "0";auto &list=listFor(id);vector<N> out;set<N> used;for(auto&s:split(b,' ')){N q=num(s);if(find(list.begin(),list.end(),q)!=list.end()&&used.insert(q).second)out.push_back(q);}for(N q:list)if(used.insert(q).second)out.push_back(q);list=move(out);return "1";}
  return "";
 }
