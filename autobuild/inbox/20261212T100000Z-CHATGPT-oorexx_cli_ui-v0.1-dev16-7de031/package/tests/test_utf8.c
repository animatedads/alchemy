#include "oorexx_cli_ui.h"
#include <assert.h>
#include <string.h>
typedef struct { unsigned char out[256]; size_t used; uint32_t keys[16]; size_t count; } Fixture;
static int write_mem(void *ctx,const unsigned char *bytes,size_t n) {
    Fixture *f=ctx;
    assert(n < sizeof f->out-f->used);
    memcpy(f->out+f->used,bytes,n);
    f->used+=n;
    return 0;
}
static int read_empty(void *ctx,unsigned char *b,size_t cap,int timeout,size_t *n) {
    (void)ctx;(void)b;(void)cap;(void)timeout;
    *n=0; return 0;
}
static void capture(void *ctx,const CliUiEvent *e) {
    Fixture *f=ctx;
    assert(f->count < 16);
    f->keys[f->count++]=e->key.codepoint;
}
int main(void) {
    Fixture f={0};
    CliUiIo io={&f,write_mem,read_empty,0};
    CliUiRenderer *r=cliui_ansi_create_with_io(&io);
    assert(r);
    r->v->set_dispatch(r,capture,&f);
    const unsigned char bytes[]={0xc3,0xa9,0xe4,0xb8,0xad,0xf0,0x9f,0x98,0x80};
    for(size_t i=0;i<sizeof bytes;++i){
        assert(cliui_ansi_feed(r,bytes+i,1)==CLIUI_OK);
        assert(r->v->poll(r,0)==CLIUI_OK);
    }
    assert(f.count==3 && f.keys[0]==233 && f.keys[1]==20013 && f.keys[2]==128512);
    const unsigned char invalid[]={0xc0,0x80,0xf0,'q'};
    assert(cliui_ansi_feed(r,invalid,sizeof invalid)==CLIUI_OK);
    assert(f.count==7 && f.keys[3]=='?' && f.keys[4]=='?' && f.keys[5]=='?' && f.keys[6]=='q');
    CliUiSize size={2,3};
    assert(r->v->set_size(r,size)==CLIUI_OK);
    assert(r->v->draw_text(r,0,0,"\xc3\xa9\xe4\xb8\xad" "X",CLIUI_STYLE_DEFAULT)==CLIUI_OK);
    assert(strcmp((const char*)f.out,"\x1b[1;1H\x1b[0m\xc3\xa9\xe4\xb8\xad\x1b[0m")==0);
    f.used=0; memset(f.out,0,sizeof f.out);
    assert(r->v->draw_text(r,0,2,"\xe4\xb8\xad",CLIUI_STYLE_DEFAULT)==CLIUI_OK);
    assert(strcmp((const char*)f.out,"\x1b[1;3H\x1b[0m\x1b[0m")==0);
    f.used=0; memset(f.out,0,sizeof f.out);
    assert(r->v->draw_text(r,1,0,"\xc2\x9b" "X\xff",CLIUI_STYLE_DEFAULT)==CLIUI_OK);
    assert(strcmp((const char*)f.out,"\x1b[2;1H\x1b[0m X?\x1b[0m")==0);
    r->v->destroy(r);
    return 0;
}
