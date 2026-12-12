#define NOMINMAX
#define UNICODE
#define _UNICODE
#include <windows.h>
#include <commctrl.h>
#include <unordered_map>
#include <deque>
#include <climits>
#include "wire_projection.h"
#include "wire_layout.h"
#include <vector>
#include <string>
#include "wire_windows_renderer.h"

struct VisibleRow {
 std::string stableId, from, subject, date;
};
struct Node {
 WireElementKind kind{}; HWND hwnd{}; WireHandle parent{};
 std::wstring text; std::string semanticId, actionInput;
 bool desiredVisible=true;
 uint64_t rangeStart{}; size_t rangeCount{}; uint64_t totalCount{};
 std::vector<VisibleRow> rows;
 std::unordered_map<std::string,size_t> rowSlots;
};
struct PendingEvent { std::string source, trigger, detailKey, detailValue; uint64_t renderedRevision; };
struct Impl {
 HINSTANCE instance{}; HWND main{}; bool reprojecting{}, committed{}, hasRevision{}, prepared{};
 uint64_t revision{}, preparedRevision{}; std::deque<PendingEvent> pending;
 std::unordered_map<WireHandle,Node> nodes;
 std::vector<WireHandle> order;
 int scroll=0;
 WireDispatch dispatch{}; void *dispatchCtx{};
};


static constexpr UINT WIRE_WM_SEMANTIC_EVENT=WM_APP+42;
static constexpr UINT WIRE_WM_REPROJECT=WM_APP+43;
static constexpr size_t WIRE_MAX_RANGE_REQUEST=100;

static HFONT wireFont(){static HFONT f=CreateFontW(-18,0,0,0,FW_NORMAL,FALSE,FALSE,FALSE,DEFAULT_CHARSET,OUT_DEFAULT_PRECIS,CLIP_DEFAULT_PRECIS,CLEARTYPE_QUALITY,DEFAULT_PITCH|FF_DONTCARE,L"Segoe UI");return f;}
static void applyFont(HWND h){SendMessageW(h,WM_SETFONT,reinterpret_cast<WPARAM>(wireFont()),TRUE);}
static std::wstring wide(const char *s){if(!s)return {};int n=MultiByteToWideChar(CP_UTF8,MB_ERR_INVALID_CHARS,s,-1,nullptr,0);if(n<=0)return {};std::wstring w((size_t)n,L'\0');if(!MultiByteToWideChar(CP_UTF8,MB_ERR_INVALID_CHARS,s,-1,w.data(),n))return {};w.pop_back();return w;}
static Impl *implOf(HWND h){return reinterpret_cast<Impl*>(GetWindowLongPtrW(h,GWLP_USERDATA));}

// Pending data is owned by this projection, never by a thread-global pointer
// in LPARAM. Revision and optional input are captured at native event time.
static bool inputText(const Node& n,std::string& out) {
 int chars=GetWindowTextLengthW(n.hwnd);
 if(chars<0||chars>65535)return false;
 std::wstring w(static_cast<size_t>(chars)+1,L'\0');
 int copied=GetWindowTextW(n.hwnd,w.data(),chars+1);
 if(copied!=chars)return false;
 int bytes=WideCharToMultiByte(CP_UTF8,WC_ERR_INVALID_CHARS,w.c_str(),-1,nullptr,0,nullptr,nullptr);
 if(bytes<=0||bytes>65536)return false;
 out.resize(static_cast<size_t>(bytes));
 if(WideCharToMultiByte(CP_UTF8,WC_ERR_INVALID_CHARS,w.c_str(),-1,out.data(),bytes,nullptr,nullptr)!=bytes)return false;
 out.pop_back();return true;
}
static void postSemantic(HWND owner,const Node& n,const char* trigger,const std::string& key,const std::string& value){
 auto* p=implOf(owner);
 if(!p||!p->dispatch||!p->committed||p->reprojecting||!IsWindowVisible(n.hwnd)||!IsWindowEnabled(n.hwnd))return;
 if(p->pending.size()>=256)return; // bounded native queue; never enqueue unbounded range hints
 if(std::string(trigger)=="RangeRequested")for(const auto& event:p->pending)
   if(event.source==n.semanticId&&event.trigger==trigger&&event.detailValue==value&&event.renderedRevision==p->revision)return;
 p->pending.push_back({n.semanticId,trigger,key,value,p->revision});
 if(!PostMessageW(owner,WIRE_WM_SEMANTIC_EVENT,0,0))p->pending.pop_back();
}
static void requestRange(Impl* p,const Node& n,uint64_t start,uint64_t count) {
 if(!count||start>=n.totalCount)return;
 if(count>WIRE_MAX_RANGE_REQUEST)count=WIRE_MAX_RANGE_REQUEST;
 if(count>n.totalCount-start)count=n.totalCount-start;
 if(start>=n.rangeStart && start-n.rangeStart<=n.rows.size() &&
    count<=n.rows.size()-(start-n.rangeStart))return;
 postSemantic(p->main,n,"RangeRequested","range",std::to_string(start)+","+std::to_string(count));
}
static void requestViewport(Impl* p,const Node& n) {
 int top=ListView_GetTopIndex(n.hwnd);
 int page=ListView_GetCountPerPage(n.hwnd);
 requestRange(p,n,top<0?0:static_cast<uint64_t>(top),page>0?static_cast<uint64_t>(page):40);
}
static Node *nodeForHwnd(Impl*p,HWND child){
 if(!p)return nullptr;
 for(auto &x:p->nodes)if(x.second.hwnd==child)return &x.second;
 return nullptr;
}
// Native geometry follows materialisation order, not semantic IDs.
static bool layout(Impl* p) {
 RECT client{}; if(!p||!p->main||!GetClientRect(p->main,&client))return false;
 std::vector<Node*> children; std::vector<wire::LayoutItem> items;
 for(auto h:p->order) {
   auto& n=p->nodes.at(h); if(n.hwnd==p->main)continue;
   children.push_back(&n);
   const bool flexible=n.kind==WIRE_VIRTUAL_LIST;
   items.push_back({n.desiredVisible,flexible,flexible?160:(n.kind==WIRE_LABEL?28:36)});
 }
 const int width=client.right-client.left,height=client.bottom-client.top;
 auto plan=wire::planLayout(items,width,height,p->scroll);
 p->scroll=plan.scroll;
 SCROLLINFO si{}; si.cbSize=sizeof(si);si.fMask=SIF_RANGE|SIF_PAGE|SIF_POS|SIF_DISABLENOSCROLL;
 si.nMin=0;si.nMax=std::max(0,plan.contentHeight-1);si.nPage=static_cast<UINT>(std::max(0,height));si.nPos=plan.scroll;
 SetScrollInfo(p->main,SB_VERT,&si,TRUE);
 for(size_t i=0;i<children.size();++i) {
   auto& n=*children[i];const auto& box=plan.rects[i];
   if(!n.desiredVisible){ShowWindow(n.hwnd,SW_HIDE);continue;}
   if(!SetWindowPos(n.hwnd,nullptr,box.x,box.y,box.width,box.height,SWP_NOZORDER|SWP_NOACTIVATE|SWP_SHOWWINDOW))return false;
 }
 return true;
}
static void relayout(Impl* p) {
 if(!p->committed)return;
 if(!layout(p)){p->committed=false;ShowWindow(p->main,SW_HIDE);PostMessageW(p->main,WIRE_WM_REPROJECT,0,0);return;}
 for(const auto& entry:p->nodes)if(entry.second.kind==WIRE_VIRTUAL_LIST&&entry.second.desiredVisible)requestViewport(p,entry.second);
}
static LRESULT CALLBACK wndproc(HWND h,UINT m,WPARAM w,LPARAM l){
 if(m==WM_NCCREATE){auto cs=reinterpret_cast<CREATESTRUCTW*>(l);SetWindowLongPtrW(h,GWLP_USERDATA,reinterpret_cast<LONG_PTR>(cs->lpCreateParams));}
 auto*p=implOf(h);
 if(m==WM_KEYDOWN&&w==VK_F5){PostMessageW(h,WIRE_WM_REPROJECT,0,0);return 0;}
 if(m==WM_COMMAND&&p&&HIWORD(w)==BN_CLICKED){
   auto* n=nodeForHwnd(p,reinterpret_cast<HWND>(l));
   if(n&&n->kind==WIRE_BUTTON){
     std::string value,key;
     if(!n->actionInput.empty()){
       Node* input=nullptr;
       for(auto& x:p->nodes)if(x.second.semanticId==n->actionInput)input=&x.second;
       if(!input||input->kind!=WIRE_TEXT_INPUT||!inputText(*input,value))return 0;
       key="text";
     }
     postSemantic(h,*n,"Click",key,value);return 0;
   }
 }
 if(m==WM_NOTIFY&&p){
   auto*hdr=reinterpret_cast<NMHDR*>(l);Node*n=nodeForHwnd(p,hdr?hdr->hwndFrom:nullptr);
   if(n&&n->kind==WIRE_VIRTUAL_LIST&&hdr->code==LVN_ODCACHEHINT){
     auto*hint=reinterpret_cast<NMLVCACHEHINT*>(l);
     uint64_t start=hint->iFrom<0?0:(uint64_t)hint->iFrom;
     uint64_t requested=hint->iTo>=hint->iFrom?(uint64_t)((int64_t)hint->iTo-hint->iFrom+1):1;
     requestRange(p,*n,start,requested);
     return 0;
   }
   if(n&&n->kind==WIRE_VIRTUAL_LIST&&hdr->code==LVN_ITEMCHANGED){
     auto* change=reinterpret_cast<NMLISTVIEW*>(l);
     if(change->iItem>=0 && (change->uChanged&LVIF_STATE) &&
        (change->uNewState&LVIS_SELECTED) && !(change->uOldState&LVIS_SELECTED)){
       auto row=static_cast<uint64_t>(change->iItem);
       if(row>=n->rangeStart&&row-n->rangeStart<n->rows.size())
         postSemantic(h,*n,"SelectionChanged","identity",n->rows[static_cast<size_t>(row-n->rangeStart)].stableId);
     }
     return 0;
   }
   if(n&&n->kind==WIRE_VIRTUAL_LIST&&hdr->code==LVN_GETDISPINFOW){
     auto*di=reinterpret_cast<NMLVDISPINFOW*>(l);
     if((di->item.mask&LVIF_TEXT)&&di->item.iItem>=0){
       // Unloaded positions are empty, never previous callback text.
       static thread_local std::wstring buffer; buffer.clear();
       di->item.pszText=buffer.data();
       uint64_t absolute=(uint64_t)di->item.iItem;
       if(absolute>=n->rangeStart&&absolute-n->rangeStart<n->rows.size()){
         auto&r=n->rows[(size_t)(absolute-n->rangeStart)];
         const std::string*value=&r.subject;
         if(di->item.iSubItem==0)value=&r.from; else if(di->item.iSubItem==2)value=&r.date;
         buffer=wide(value->c_str());
         di->item.pszText=buffer.data();
       }
     }
     return 0;
   }
 }
 if(m==WM_SIZE&&p){if(w!=SIZE_MINIMIZED)relayout(p);return 0;}
 if(m==WM_VSCROLL&&p&&l==0&&p->committed){
   SCROLLINFO si{};si.cbSize=sizeof(si);si.fMask=SIF_ALL;
   if(!GetScrollInfo(h,SB_VERT,&si))return 0;
   switch(LOWORD(w)){
     case SB_LINEUP:p->scroll-=32;break;
     case SB_LINEDOWN:p->scroll+=32;break;
     case SB_PAGEUP:p->scroll-=static_cast<int>(si.nPage);break;
     case SB_PAGEDOWN:p->scroll+=static_cast<int>(si.nPage);break;
     case SB_THUMBTRACK:case SB_THUMBPOSITION:p->scroll=si.nTrackPos;break;
     case SB_TOP:p->scroll=0;break;
     case SB_BOTTOM:p->scroll=si.nMax;break;
     default:return 0;
   }
   relayout(p);return 0;
 }
 if(m==WM_DESTROY){if(p){p->committed=false;p->pending.clear();}if(!p||!p->reprojecting)PostQuitMessage(0);return 0;}
 return DefWindowProcW(h,m,w,l);
}
static void destroy(WireRenderer*r){if(!r)return;auto*p=(Impl*)r->impl;if(p){p->reprojecting=true;p->committed=false;p->pending.clear();for(auto &x:p->nodes)if(x.second.hwnd&&x.second.hwnd!=p->main)DestroyWindow(x.second.hwnd);if(p->main)DestroyWindow(p->main);delete p;}delete r;}
static WireResult create(WireRenderer*r,WireHandle h,WireElementKind k,WireHandle parent){
 auto*p=(Impl*)r->impl;if(!p||p->nodes.count(h))return WIRE_ESTATE;
 HWND ph=parent&&p->nodes.count(parent)?p->nodes[parent].hwnd:nullptr;HWND hw=nullptr;DWORD style=WS_CHILD;
 if(k==WIRE_WINDOW?(parent!=0||p->main!=nullptr):(ph==nullptr||ph!=p->main))return WIRE_ENOTSUP;
 if(k==WIRE_WINDOW){WNDCLASSW wc{};wc.lpfnWndProc=wndproc;wc.hInstance=p->instance;wc.lpszClassName=L"WireUIWindow";wc.hCursor=LoadCursor(nullptr,IDC_ARROW);wc.hbrBackground=(HBRUSH)(COLOR_WINDOW+1);RegisterClassW(&wc);hw=CreateWindowExW(0,wc.lpszClassName,L"Wire UI",WS_OVERLAPPEDWINDOW|WS_VSCROLL|WS_CLIPCHILDREN,CW_USEDEFAULT,CW_USEDEFAULT,900,650,nullptr,nullptr,p->instance,p);p->main=hw;}
 else if(k==WIRE_LABEL)hw=CreateWindowW(L"STATIC",L"",style|SS_NOPREFIX|SS_ENDELLIPSIS,0,0,0,0,ph,nullptr,p->instance,nullptr);
 else if(k==WIRE_BUTTON)hw=CreateWindowW(L"BUTTON",L"",style|BS_PUSHBUTTON,0,0,0,0,ph,(HMENU)(UINT_PTR)h,p->instance,nullptr);
 else if(k==WIRE_TEXT_INPUT)hw=CreateWindowExW(WS_EX_CLIENTEDGE,L"EDIT",L"",style|ES_AUTOHSCROLL,0,0,0,0,ph,(HMENU)(UINT_PTR)h,p->instance,nullptr);
 else if(k==WIRE_SCROLL||k==WIRE_STACK||k==WIRE_SPLIT||k==WIRE_DOCUMENT)hw=CreateWindowW(L"STATIC",L"",style,0,0,100,100,ph,nullptr,p->instance,nullptr);
 else if(k==WIRE_VIRTUAL_LIST){
   hw=CreateWindowW(WC_LISTVIEWW,L"",style|LVS_REPORT|LVS_OWNERDATA|LVS_SINGLESEL,0,0,0,0,ph,(HMENU)(UINT_PTR)h,p->instance,nullptr);
   LVCOLUMNW col{};col.mask=LVCF_TEXT|LVCF_WIDTH;
   col.cx=180;col.pszText=(LPWSTR)L"From";ListView_InsertColumn(hw,0,&col);
   col.cx=470;col.pszText=(LPWSTR)L"Subject";ListView_InsertColumn(hw,1,&col);
   col.cx=140;col.pszText=(LPWSTR)L"Date";ListView_InsertColumn(hw,2,&col);
 } else return WIRE_ENOTSUP;
 if(!hw)return WIRE_ESTATE;applyFont(hw);p->nodes[h]=Node{k,hw,parent,{},std::to_string(h),{}};p->order.push_back(h);return WIRE_OK;
}
static WireResult set_property(WireRenderer*r,WireHandle h,const WireProperty*pr){
 auto*p=(Impl*)r->impl;if(!p||!pr||!pr->key||!p->nodes.count(h))return WIRE_EINVAL;auto&n=p->nodes[h];std::string k=pr->key;
 if(k=="semanticId"){n.semanticId=pr->value?pr->value:"";return n.semanticId.empty()?WIRE_EINVAL:WIRE_OK;}
 if(k=="actionInput"&&n.kind==WIRE_BUTTON){
   for(const auto& x:p->nodes)if(x.second.kind==WIRE_TEXT_INPUT&&x.second.semanticId==(pr->value?pr->value:"")){n.actionInput=pr->value;return WIRE_OK;}
   return WIRE_EINVAL;
 }
 if(k=="text"||k=="label"||k=="title"){
   n.text=wide(pr->value);if(pr->value&&*pr->value&&n.text.empty())return WIRE_EINVAL;
   return SetWindowTextW(n.hwnd,n.text.c_str())?WIRE_OK:WIRE_ESTATE;
 }
 if(k=="visible"){n.desiredVisible=pr->value&&std::string(pr->value)=="true";return WIRE_OK;}
 if(k=="enabled"){EnableWindow(n.hwnd,!(pr->value&&std::string(pr->value)=="false"));return WIRE_OK;}
 if(k=="itemCount"&&n.kind==WIRE_VIRTUAL_LIST){uint64_t count;if(!pr->value||!wire::number(pr->value,count)||count>INT_MAX)return WIRE_EINVAL;n.totalCount=count;return SendMessageW(n.hwnd,LVM_SETITEMCOUNT,(WPARAM)count,LVSICF_NOINVALIDATEALL)?WIRE_OK:WIRE_ESTATE;}
 return WIRE_ENOTSUP;
}
static WireResult remove_node(WireRenderer*r,WireHandle h){auto*p=(Impl*)r->impl;if(!p||!p->nodes.count(h))return WIRE_EINVAL;if(p->nodes[h].hwnd)DestroyWindow(p->nodes[h].hwnd);p->nodes.erase(h);p->order.erase(std::remove(p->order.begin(),p->order.end(),h),p->order.end());return WIRE_OK;}
static WireResult set_dispatch(WireRenderer*r,WireDispatch fn,void*ctx){auto*p=(Impl*)r->impl;if(!p)return WIRE_EINVAL;p->dispatch=fn;p->dispatchCtx=ctx;return WIRE_OK;}
/* Deliberately unsupported: Windows never receives a backing-state callback. */
static WireResult bind_list(WireRenderer*,WireHandle,const WireListSource*){return WIRE_ENOTSUP;}
static WireResult show_list(WireRenderer*r,WireHandle h,uint64_t start,size_t count){
 auto*p=(Impl*)r->impl;if(!p||!p->nodes.count(h)||p->nodes[h].kind!=WIRE_VIRTUAL_LIST||count>WIRE_MAX_RANGE_REQUEST)return WIRE_EINVAL;
 auto&n=p->nodes[h];if(start>n.totalCount||count>n.totalCount-start)return WIRE_EINVAL;n.rangeStart=start;n.rangeCount=count;n.rows.clear();n.rowSlots.clear();n.rows.reserve(count);ListView_SetItemState(n.hwnd,-1,0,LVIS_SELECTED|LVIS_FOCUSED);InvalidateRect(n.hwnd,nullptr,TRUE);return WIRE_OK;
}
static WireResult rowprop(WireRenderer*r,WireHandle h,const WireListRowProperty*pr){
 auto*p=(Impl*)r->impl;if(!p||!pr||!pr->stable_id||!pr->key||!p->nodes.count(h))return WIRE_EINVAL;auto&n=p->nodes[h];if(n.kind!=WIRE_VIRTUAL_LIST)return WIRE_EINVAL;
 std::string sid=pr->stable_id;if(sid.empty())return WIRE_EINVAL;size_t slot;
 auto it=n.rowSlots.find(sid);if(it==n.rowSlots.end()){if(n.rows.size()>=n.rangeCount)return WIRE_ESTATE;slot=n.rows.size();n.rowSlots[sid]=slot;n.rows.push_back(VisibleRow{});n.rows.back().stableId=sid;}else slot=it->second;
 auto&row=n.rows[slot];std::string key=pr->key,value=pr->value?pr->value:"";
 if(key=="from")row.from=value;else if(key=="subject")row.subject=value;else if(key=="date")row.date=value;else return WIRE_ENOTSUP;
 if(n.hwnd)InvalidateRect(n.hwnd,nullptr,FALSE);return WIRE_OK;
}
static void clearRevisionPresentation(Impl* p) {
 p->pending.clear(); // queued events never relabelled to a later revision
 for(auto& x:p->nodes)if(x.second.kind==WIRE_VIRTUAL_LIST){
   auto& n=x.second;n.rows.clear();n.rowSlots.clear();n.rangeCount=0;
   ListView_SetItemState(n.hwnd,-1,0,LVIS_SELECTED|LVIS_FOCUSED);
   InvalidateRect(n.hwnd,nullptr,TRUE);
 }
}
static WireResult set_projection_revision(WireRenderer* r,uint64_t revision,int valid){
 auto* p=static_cast<Impl*>(r->impl);if(!p)return WIRE_EINVAL;
 p->committed=false;
 if(p->hasRevision&&revision<p->revision)return WIRE_ESTATE;
 bool changed=!p->hasRevision||revision!=p->revision;
 if(!valid){
   p->prepared=changed;
   p->preparedRevision=revision;
   if(changed)clearRevisionPresentation(p);
   return WIRE_OK;
 }
 // A prepared target was already cleared before new rows were written.
 if(changed&&(!p->prepared||p->preparedRevision!=revision))clearRevisionPresentation(p);
 p->prepared=false;
 if(!layout(p))return WIRE_ESTATE;
 p->revision=revision;p->hasRevision=p->committed=true;
 for(const auto& x:p->nodes)if(x.second.kind==WIRE_WINDOW)ShowWindow(x.second.hwnd,x.second.desiredVisible?SW_SHOW:SW_HIDE);
 if(changed&&p->dispatch)for(auto& x:p->nodes)if(x.second.kind==WIRE_VIRTUAL_LIST)requestViewport(p,x.second);
 return WIRE_OK;
}
static WireResult run(WireRenderer*r){
 auto*p=(Impl*)r->impl;if(!p||!p->committed)return WIRE_ESTATE;
 for(auto&x:p->nodes)if(x.second.kind==WIRE_VIRTUAL_LIST)requestViewport(p,x.second);
 MSG msg;int status;
 while((status=GetMessageW(&msg,nullptr,0,0))>0){
   if((msg.hwnd==p->main&&msg.message==WIRE_WM_REPROJECT)||
      (msg.message==WM_KEYDOWN&&msg.wParam==VK_F5&&(msg.hwnd==p->main||IsChild(p->main,msg.hwnd)))){
     p->reprojecting=true;break;
   }
   if(msg.hwnd==p->main&&msg.message==WIRE_WM_SEMANTIC_EVENT){
     if(!p->pending.empty()){
       auto pending=std::move(p->pending.front());p->pending.pop_front();
       if(p->committed&&pending.renderedRevision==p->revision&&p->dispatch){
         WireNativeEvent ev{pending.source.c_str(),pending.trigger.c_str(),pending.detailKey.c_str(),pending.detailValue.c_str(),pending.renderedRevision};
         p->dispatch(p->dispatchCtx,&ev);
       }
       if(!p->committed){p->reprojecting=true;ShowWindow(p->main,SW_HIDE);break;}
     }
     continue;
   }
   TranslateMessage(&msg);DispatchMessageW(&msg);
 }
 p->pending.clear();
 if(p->reprojecting)return WIRE_REPROJECT;
 return status<0?WIRE_ESTATE:WIRE_OK;
}
static WireResult read_property(WireRenderer*r,WireHandle h,const char*key,char*out,size_t capacity,size_t*required){
 auto*p=(Impl*)r->impl;if(!p||!key||!required||!p->nodes.count(h))return WIRE_EINVAL;
 auto&n=p->nodes[h];if(std::string(key)!="text"||n.kind!=WIRE_TEXT_INPUT)return WIRE_ENOTSUP;
 std::string value;if(!inputText(n,value))return WIRE_ESTATE;
 *required=value.size()+1;if(!out||capacity<*required)return WIRE_EINVAL;
 std::copy(value.begin(),value.end(),out);out[value.size()]='\0';return WIRE_OK;
}
static const WireRendererVTable VT={WIRE_RENDERER_ABI,destroy,create,set_property,remove_node,set_dispatch,bind_list,show_list,rowprop,run,read_property,set_projection_revision};
extern "C" WireRenderer *wire_windows_renderer_create(void){auto*r=new WireRenderer;auto*p=new Impl;p->instance=GetModuleHandleW(nullptr);r->v=&VT;r->impl=p;return r;}
