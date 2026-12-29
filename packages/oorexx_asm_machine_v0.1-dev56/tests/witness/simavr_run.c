/* simavr_run.c CHIP ELF [stimuli FILE] [input FILE] [volt N=mV]... - a whole program on simavr: what it sends on its serial port, then
 * the changes of its pins with their clocks on lines "PIN clock level".  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <simavr/sim_avr.h>
#include <simavr/sim_elf.h>
#include <simavr/avr_ioport.h>
#include <simavr/avr_uart.h>
#include <simavr/avr_adc.h>
static avr_t*a; static char in[1000]; static int ni,pi,ready=1; static avr_cycle_count_t next; static FILE*pins;
static void out(struct avr_irq_t*i,uint32_t v,void*p){ putchar(v); }
static void xon(struct avr_irq_t*i,uint32_t v,void*p){ ready=1; } static void xoff(struct avr_irq_t*i,uint32_t v,void*p){ ready=0; }
static int level[256];
static void pin(struct avr_irq_t*i,uint32_t v,void*p){ long k=(long)p; if(level[k]!=(int)v){ level[k]=v; fprintf(pins,"P%c%ld %llu %u\n",(char)('A'+k/8),k%8,(unsigned long long)a->cycle,v);} }
int main(int c,char**v){
  elf_firmware_t f; memset(&f,0,sizeof f); if(elf_read_firmware(v[2],&f)) return 2; a=avr_make_mcu_by_name(v[1]); avr_init(a); a->log=0; a->frequency=16000000; f.frequency=16000000; avr_load_firmware(a,&f); a->vcc=a->avcc=a->aref=5000;
  uint32_t fl=0; avr_ioctl(a,AVR_IOCTL_UART_GET_FLAGS('0'),&fl); fl&=~AVR_UART_FLAG_STDIO; fl&=~AVR_UART_FLAG_POLL_SLEEP; avr_ioctl(a,AVR_IOCTL_UART_SET_FLAGS('0'),&fl);
  avr_irq_register_notify(avr_io_getirq(a,AVR_IOCTL_UART_GETIRQ('0'),UART_IRQ_OUTPUT),out,0);
  static struct{long t;char p;int b,v;}ev[1000]; int ne=0,ke=0; pins=tmpfile();
  for(int i=3;i<c;i++){
    if(!strcmp(v[i],"stimuli")){ FILE*g=fopen(v[++i],"r"); char l[100]; while(fgets(l,100,g)) if(l[0]!='#'&&sscanf(l,"%ld P%c%d %d",&ev[ne].t,&ev[ne].p,&ev[ne].b,&ev[ne].v)==4) ne++; }
    else if(!strcmp(v[i],"input")){ FILE*g=fopen(v[++i],"r"); ni=fread(in,1,1000,g); }
    else if(!strcmp(v[i],"volt")){ int n,mv; sscanf(v[++i],"%d=%d",&n,&mv); avr_raise_irq(avr_io_getirq(a,AVR_IOCTL_ADC_GETIRQ,n),mv); } }
  for(int p='A';p<='L';p++) for(long b=0;b<8;b++){ avr_irq_t*q=avr_io_getirq(a,AVR_IOCTL_IOPORT_GETIRQ(p),b); if(q){ level[(p-'A')*8+b]=0; avr_irq_register_notify(q,pin,(void*)((p-'A')*8+b)); } }
  unsigned long long last=0; int same=0;
  for(;;){
    while(ke<ne&&ev[ke].t<=(long)a->cycle){ avr_raise_irq(avr_io_getirq(a,AVR_IOCTL_IOPORT_GETIRQ(ev[ke].p),ev[ke].b),ev[ke].v); ke++; }
    if(pi<ni&&(a->data[0xC1]&16)&&a->cycle>=next&&!(a->data[0xC0]&128)){ if(next){ avr_raise_irq(avr_io_getirq(a,AVR_IOCTL_UART_GETIRQ('0'),UART_IRQ_INPUT),(uint8_t)in[pi++]); } next=a->cycle+160; }
    avr_flashaddr_t was=a->pc; int s=avr_run(a);
    if(s==cpu_Done||s==cpu_Crashed) break;
    if(!a->sreg[7]&&a->pc==was) break;
    if(a->cycle>200000000ULL){ puts("no end"); break; }
  }
  printf("\n== pins\n"); rewind(pins); char l[100]; while(fgets(l,100,pins)) fputs(l,stdout);
  printf("== %llu clocks\n",(unsigned long long)a->cycle); return 0; }
