#include "slots.h"
#include <string.h>
static unsigned get(const unsigned char*p){return (unsigned)p[0]|(unsigned)p[1]<<8|(unsigned)p[2]<<16|(unsigned)p[3]<<24;}
static void put(unsigned char*p,unsigned v){for(unsigned i=0;i<4;i++)p[i]=(unsigned char)(v>>(8*i));}
static int name_ok(const unsigned char*p,size_t n){
    if(!n||n>CRX_SLOT_NAME)return 0;
    size_t start=0;
    for(size_t i=0;i<=n;i++){
        if(i==n||p[i]=='/'){
            size_t len=i-start;
            if(!len||(len==1&&p[start]=='.')||(len==2&&p[start]=='.'&&p[start+1]=='.'))return 0;
            start=i+1;
        }else if(!((p[i]>='A'&&p[i]<='Z')||(p[i]>='a'&&p[i]<='z')||
                  (p[i]>='0'&&p[i]<='9')||p[i]=='_'||p[i]=='-'||p[i]=='.'))return 0;
    }
    return !(n==8&&!memcmp(p,"json.cls",8))&&!(n==18&&!memcmp(p,"logicalwrapper.cls",18))&&!(n==12&&!memcmp(p,"rxregexp.cls",12));
}
static int lookup(const crx_slots*s,const unsigned char*name,size_t len){
    if(!name_ok(name,len))return -1;
    for(size_t i=0;i<s->count;i++)
        if(s->items[i].name_len==len&&!memcmp(s->items[i].name,name,len))return (int)i;
    return -1;
}
int crx_slots_decode(crx_slots*s,crx2_task*t,const unsigned char*w,size_t wn,
                     const unsigned char*d,size_t dn,size_t count){
    if(!s||!t||!w||wn<20||memcmp(w,"CRXSLOT1",8)||count>CRX_SLOT_MAX||(!d&&dn))return 0;
    memset(s,0,sizeof *s);s->destination=-1;
    size_t inner=get(w+8),bindings=get(w+12),dest=get(w+16),pos=20,at=0,total=0;
    if(inner>wn-pos||bindings>CRX_TASK_ARG_MAX||dest>CRX_SLOT_NAME||
       !crx2_decode(t,w+pos,inner))return 0;
    pos+=inner;
    for(size_t i=0;i<count;i++){
        if(dn-at<16)return 0;
        unsigned kind=get(d+at),nn=get(d+at+4),cap=get(d+at+8),bn=get(d+at+12);at+=16;
        if(kind<1||kind>3||!nn||nn>CRX_SLOT_NAME||nn>dn-at||cap>CRX_SLOT_BYTES-total||
           (kind==1?bn!=cap:(!cap||bn))||bn>dn-at-nn||!name_ok(d+at,nn)||
           lookup(s,d+at,nn)>=0)return 0;
        crx_slot *v=&s->items[s->count++];v->kind=kind;v->cap=cap;v->name=d+at;v->name_len=nn;
        at+=nn;v->data=d+at;v->size=bn;at+=bn;total+=cap;
    }
    if(at!=dn)return 0;
    unsigned used=0;
    for(size_t i=0;i<bindings;i++){
        if(wn-pos<8)return 0;
        unsigned index=get(w+pos),nn=get(w+pos+4);pos+=8;
        if(index>=t->count||(used&(1u<<index))||nn>wn-pos||t->args[index].type!=CRX2_STRING||t->args[index].size)return 0;
        int slot=lookup(s,w+pos,nn);if(slot<0)return 0;
        const crx_slot *v=&s->items[slot];
        if(v->size>CRX2_STRING_MAX)return 0;
        t->args[index]=(crx2_value){CRX2_STRING,v->data,v->size};
        used|=1u<<index;pos+=nn;
    }
    if(dest!=wn-pos)return 0;
    if(dest){int index=lookup(s,w+pos,dest);if(index<0||s->items[index].kind==1)return 0;s->destination=index;}
    return 1;
}
int crx_slots_export(const crx_slots*s,const unsigned char*r,size_t rn,unsigned char*out,
                     size_t capacity,size_t*written,unsigned*count){
    if(!s||!r||rn<16||memcmp(r,"CRXRES02",8)||!out||!written||!count)return 0;
    unsigned n=get(r+12);if(n!=rn-16)return 0;
    if(s->destination>=0&&(size_t)s->destination>=s->count)return 0;
    if(s->destination>=0&&n>s->items[s->destination].cap)return 0;
    size_t need=0;unsigned c=0;
    for(size_t i=0;i<s->count;i++)if(s->items[i].kind==3){
        size_t len=(int)i==s->destination?n:0;
        if(need>capacity||16+len>capacity-need)return 0;
        need+=16+len;c++;
    }
    size_t pos=0;
    for(size_t i=0;i<s->count;i++)if(s->items[i].kind==3){
        unsigned present=(int)i==s->destination,len=present?n:0;
        put(out+pos,(unsigned)i);put(out+pos+4,present);put(out+pos+8,len);put(out+pos+12,0);pos+=16;
        if(len){memcpy(out+pos,r+16,len);pos+=len;}
    }
    *written=pos;*count=c;return 1;
}
