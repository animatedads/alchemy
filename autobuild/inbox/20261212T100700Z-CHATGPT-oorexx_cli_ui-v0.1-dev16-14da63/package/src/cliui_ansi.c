#include "oorexx_cli_ui.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "cliui_unicode_ranges.h"

typedef struct {
 CliUiIo io;
 CliUiDispatch dispatch; void *dispatch_ctx;
 CliUiSize size;
 unsigned char pending[32]; size_t pending_n;
 unsigned char utf8[4]; size_t utf8_n;
} Ansi;
static Ansi *A(CliUiRenderer *r){ return (Ansi*)r->impl; }
static int wr(CliUiRenderer *r,const char*s){size_t n=strlen(s);return A(r)->io.write&&A(r)->io.write(A(r)->io.ctx,(const unsigned char*)s,n)==0?0:-1;}
static CliUiResult emit_key(CliUiRenderer*r,CliUiKeyKind kind,uint32_t mods,uint32_t cp){Ansi*a=A(r);if(!a->dispatch)return CLIUI_OK;CliUiEvent e;memset(&e,0,sizeof e);e.kind=CLIUI_EVENT_KEY;e.key.kind=kind;e.key.modifiers=mods;e.key.codepoint=cp;a->dispatch(a->dispatch_ctx,&e);return CLIUI_OK;}
static CliUiResult ansi_set_dispatch(CliUiRenderer*r,CliUiDispatch fn,void*ctx){A(r)->dispatch=fn;A(r)->dispatch_ctx=ctx;return CLIUI_OK;}
static CliUiResult ansi_set_size(CliUiRenderer*r,CliUiSize s){if(s.rows<1||s.cols<1)return CLIUI_EINVAL;A(r)->size=s;return CLIUI_OK;}
static CliUiResult ansi_begin(CliUiRenderer*r){return wr(r,"\x1b[H\x1b[2J")?CLIUI_EIO:CLIUI_OK;}
static const char* sgr(CliUiStyleClass s){switch(s){case CLIUI_STYLE_KEYWORD:return"\x1b[1;34m";case CLIUI_STYLE_STRING:return"\x1b[32m";case CLIUI_STYLE_COMMENT:return"\x1b[2;37m";case CLIUI_STYLE_NUMBER:return"\x1b[35m";case CLIUI_STYLE_TYPE:return"\x1b[36m";case CLIUI_STYLE_SYMBOL:return"\x1b[33m";case CLIUI_STYLE_ERROR:return"\x1b[1;31m";case CLIUI_STYLE_SELECTION:return"\x1b[7m";case CLIUI_STYLE_STATUS:return"\x1b[1m";default:return"\x1b[0m";}}
/* Shared deterministic Unicode 15 scalar-width policy. No locale mutation. */
static size_t utf8_expected(unsigned first) {
    if (first < 128) return 1;
    if (first >= 194 && first <= 223) return 2;
    if (first >= 224 && first <= 239) return 3;
    if (first >= 240 && first <= 244) return 4;
    return 0;
}
static size_t utf8_decode(const unsigned char *bytes, size_t length, uint32_t *scalar) {
    size_t needed = utf8_expected(bytes[0]);
    *scalar = '?';
    if (!needed || needed > length) return 1;
    uint32_t cp = bytes[0] & (needed == 1 ? 127u : needed == 2 ? 31u : needed == 3 ? 15u : 7u);
    for (size_t i = 1; i < needed; ++i) {
        if (bytes[i] < 128 || bytes[i] > 191) return 1;
        cp = cp * 64u + bytes[i] - 128u;
    }
    if ((needed == 3 && cp < 2048u) || (needed == 4 && cp < 65536u) ||
        (cp >= 55296u && cp <= 57343u) || cp > 1114111u) return 1;
    *scalar = cp;
    return needed;
}
static int in_ranges(uint32_t cp, const CliUiUnicodeRange *ranges, size_t count) {
    size_t low = 0, high = count;
    while (low < high) {
        size_t mid = low + (high-low)/2;
        if (cp < ranges[mid].first) high = mid;
        else if (cp > ranges[mid].last) low = mid+1;
        else return 1;
    }
    return 0;
}
#define IN_RANGES(cp, table) in_ranges(cp, table, sizeof(table)/sizeof((table)[0]))
static CliUiResult ansi_text(CliUiRenderer*r,int row,int col,const char*t,CliUiStyleClass s){
    Ansi*a=A(r); char b[64];
    if(row<0||col<0||row>=a->size.rows||col>=a->size.cols||!t)return CLIUI_EINVAL;
    size_t limit=(size_t)(a->size.cols-col),n=strlen(t),used=0,out=0;
    char *safe=(char*)malloc(n+1); if(!safe)return CLIUI_EIO;
    int base_visible=0;
    for(size_t i=0;i<n;){
        uint32_t cp;
        size_t bytes=utf8_decode((const unsigned char*)t+i,n-i,&cp);
        int control=cp<32u||(cp>=127u&&cp<=159u)||IN_RANGES(cp,format_ranges);
        size_t width=control?1u:IN_RANGES(cp,zero_ranges)?0u:IN_RANGES(cp,wide_ranges)?2u:1u;
        if(width>limit-used)break;
        if(width||base_visible){
            if(control)safe[out++]=' ';
            else if(cp<128u)safe[out++]=(char)cp;
            else {memcpy(safe+out,t+i,bytes);out+=bytes;}
        }
        if(width){used+=width;base_visible=1;}
        i+=bytes;
    }
    safe[out]=0;
    snprintf(b,sizeof b,"\x1b[%d;%dH",row+1,col+1);
    int bad=wr(r,b)||wr(r,sgr(s))||wr(r,safe)||wr(r,"\x1b[0m");
    free(safe); return bad?CLIUI_EIO:CLIUI_OK;
}
static CliUiResult ansi_rule(CliUiRenderer*r,int row,int col,int width,uint32_t glyph,CliUiStyleClass s){if(width<0||glyph>127)return CLIUI_EINVAL;char *b=(char*)malloc((size_t)width+1);if(!b)return CLIUI_EIO;memset(b,(int)(glyph?glyph:'-'),(size_t)width);b[width]=0;CliUiResult q=ansi_text(r,row,col,b,s);free(b);return q;}
static CliUiResult ansi_cursor(CliUiRenderer*r,int row,int col,int visible){char b[64];if(row<0||col<0||row>=A(r)->size.rows||col>=A(r)->size.cols)return CLIUI_EINVAL;snprintf(b,sizeof b,"\x1b[%d;%dH\x1b[?25%c",row+1,col+1,visible?'h':'l');return wr(r,b)?CLIUI_EIO:CLIUI_OK;}
static CliUiResult ansi_end(CliUiRenderer*r){return wr(r,"\x1b[0m")?CLIUI_EIO:CLIUI_OK;}
static void destroy(CliUiRenderer*r){if(!r)return;Ansi*a=A(r);if(a&&a->io.close)a->io.close(a->io.ctx);free(r->impl);free(r);}
static CliUiResult decode_seq(CliUiRenderer*r,const unsigned char*s,size_t n){uint32_t mods=0;unsigned final=0;if(n==3&&s[0]==27&&s[1]=='['){final=s[2];switch(final){case'A':return emit_key(r,CLIUI_KEY_UP,0,0);case'B':return emit_key(r,CLIUI_KEY_DOWN,0,0);case'C':return emit_key(r,CLIUI_KEY_RIGHT,0,0);case'D':return emit_key(r,CLIUI_KEY_LEFT,0,0);case'H':return emit_key(r,CLIUI_KEY_HOME,0,0);case'F':return emit_key(r,CLIUI_KEY_END,0,0);case'Z':return emit_key(r,CLIUI_KEY_BACKTAB,CLIUI_MOD_SHIFT,0);}}if(n==6&&s[0]==27&&s[1]=='['&&s[2]=='1'&&s[3]==';'&&s[4]=='2'){mods=CLIUI_MOD_SHIFT;final=s[5];switch(final){case'A':return emit_key(r,CLIUI_KEY_UP,mods,0);case'B':return emit_key(r,CLIUI_KEY_DOWN,mods,0);case'C':return emit_key(r,CLIUI_KEY_RIGHT,mods,0);case'D':return emit_key(r,CLIUI_KEY_LEFT,mods,0);case'H':return emit_key(r,CLIUI_KEY_HOME,mods,0);case'F':return emit_key(r,CLIUI_KEY_END,mods,0);}}if(n==4&&s[0]==27&&s[1]=='['&&s[3]=='~'){switch(s[2]){case'1':return emit_key(r,CLIUI_KEY_HOME,0,0);case'3':return emit_key(r,CLIUI_KEY_DELETE,0,0);case'4':return emit_key(r,CLIUI_KEY_END,0,0);case'5':return emit_key(r,CLIUI_KEY_PAGE_UP,0,0);case'6':return emit_key(r,CLIUI_KEY_PAGE_DOWN,0,0);}}if(n==1&&s[0]==27)return emit_key(r,CLIUI_KEY_ESCAPE,0,0);return CLIUI_ENOTSUP;}
static void emit_byte(CliUiRenderer*r,unsigned c){
    if(c==127||c==8)emit_key(r,CLIUI_KEY_BACKSPACE,0,0);
    else if(c=='\r'||c=='\n')emit_key(r,CLIUI_KEY_ENTER,0,0);
    else if(c=='\t')emit_key(r,CLIUI_KEY_TAB,0,0);
    else if(c>=1&&c<=26)emit_key(r,CLIUI_KEY_TEXT,CLIUI_MOD_CTRL,(uint32_t)('a'+c-1));
    else emit_key(r,CLIUI_KEY_TEXT,0,c);
}
static void emit_utf8_byte(CliUiRenderer *r, unsigned c) {
    Ansi *a=A(r);
    if(a->utf8_n){
        if(c>=128u&&c<=191u){
            a->utf8[a->utf8_n++]=(unsigned char)c;
            if(a->utf8_n==utf8_expected(a->utf8[0])){
                uint32_t scalar;
                utf8_decode(a->utf8,a->utf8_n,&scalar);
                a->utf8_n=0;
                emit_key(r,CLIUI_KEY_TEXT,0,scalar);
            }
            return;
        }
        a->utf8_n=0;
        emit_key(r,CLIUI_KEY_TEXT,0,'?');
    }
    if(c<128u)emit_byte(r,c);
    else if(utf8_expected(c))a->utf8[a->utf8_n++]=(unsigned char)c;
    else emit_key(r,CLIUI_KEY_TEXT,0,'?');
}
CliUiResult cliui_ansi_feed(CliUiRenderer*r,const unsigned char*b,size_t n){
    if(!r||!b)return CLIUI_EINVAL;
    Ansi*a=A(r);
    for(size_t i=0;i<n;i++){
        unsigned c=b[i];
        if(!a->pending_n){
            if(c==27){
                if(a->utf8_n){a->utf8_n=0;emit_key(r,CLIUI_KEY_TEXT,0,'?');}
                a->pending[a->pending_n++]=27;
            }
            else emit_utf8_byte(r,c);
            continue;
        }
        if(a->pending_n==1 && c!='['){
            emit_key(r,CLIUI_KEY_ESCAPE,0,0); a->pending_n=0;
            if(c==27){
                if(a->utf8_n){a->utf8_n=0;emit_key(r,CLIUI_KEY_TEXT,0,'?');}
                a->pending[a->pending_n++]=27;
            }
            else emit_utf8_byte(r,c);
            continue;
        }
        if(a->pending_n==sizeof a->pending){a->pending_n=0;continue;}
        a->pending[a->pending_n++]=(unsigned char)c;
        if(a->pending_n>2 && c>=0x40 && c<=0x7e){
            decode_seq(r,a->pending,a->pending_n); a->pending_n=0;
        }
    }
    return CLIUI_OK;
}
static CliUiResult ansi_poll(CliUiRenderer*r,int timeout_ms){
    Ansi*a=A(r); unsigned char b[63]; size_t n=0;
    if(!a->io.read)return CLIUI_ENOTSUP;
    int wait=timeout_ms;
    if(a->pending_n && (wait<0||wait>30))wait=30;
    if(a->io.read(a->io.ctx,b,sizeof b,wait,&n)!=0)return CLIUI_EIO;
    if(n)return cliui_ansi_feed(r,b,n);
    if(a->pending_n==1)emit_key(r,CLIUI_KEY_ESCAPE,0,0);
    a->pending_n=0;
    return CLIUI_OK;
}
static const CliUiRendererVTable VT={OOREXX_CLI_UI_ABI,destroy,ansi_set_dispatch,ansi_set_size,ansi_begin,ansi_text,ansi_rule,ansi_cursor,ansi_end,ansi_poll};
CliUiRenderer *cliui_ansi_create_with_io(const CliUiIo *io){if(!io||!io->write)return NULL;CliUiRenderer*r=(CliUiRenderer*)calloc(1,sizeof*r);Ansi*a=(Ansi*)calloc(1,sizeof*a);if(!r||!a){free(r);free(a);return NULL;}a->io=*io;a->size.rows=24;a->size.cols=80;r->v=&VT;r->impl=a;return r;}
#ifndef CLIUI_WITH_CURSES
CliUiRenderer *cliui_curses_create(void){return NULL;}
#endif
