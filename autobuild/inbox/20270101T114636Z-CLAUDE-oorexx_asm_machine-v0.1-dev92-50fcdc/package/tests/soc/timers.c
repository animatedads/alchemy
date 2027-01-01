/* timers.c - counting, compare matches, overflows and prescalers, measured with the timers themselves */
#include "check.h"
static volatile uint16_t a,b,o,w; static volatile uint16_t at;
ISR(TIMER0_OVF_vect){ o++; } ISR(TIMER0_COMPA_vect){ a++; } ISR(TIMER0_COMPB_vect){ b++; }
ISR(TIMER2_OVF_vect){ w++; } ISR(TIMER1_COMPA_vect){ at=TCNT1; a++; }
static uint16_t span(uint16_t n){ uint16_t t; TCCR1A=0; TCCR1B=0; TCNT1=0; TCCR1B=1<<CS10; while(TCNT1<n); t=TCNT1; TCCR1B=0; return t; }
int main(void){ start(); sei();
  static const uint8_t cs[]={1,2,3,4,5};
  for(uint8_t i=0;i<4;i++){ o=a=b=0; TCCR0A=0; TCNT0=0; OCR0A=100; OCR0B=200; TIFR0=7; TIMSK0=7; GTCCR=1; TCCR0B=cs[i]; span(10000); TCCR0B=0; TIMSK0=0;
    say("normal ovf",o); say("compa",a); say("compb",b); say("tcnt",TCNT0>>(i==0?7:i==1?3:0)); }
  o=a=b=0; TCCR0A=2; TCNT0=0; OCR0A=49; OCR0B=20; TIFR0=7; TIMSK0=7; TCCR0B=2; span(10000); TCCR0B=0; TIMSK0=0; say("ctc ovf",o); say("compa",a); say("compb",b);
  o=a=b=0; TCCR0A=3; TCNT0=0; OCR0A=30; OCR0B=255; TIFR0=7; TIMSK0=7; TCCR0B=2; span(10000); TCCR0B=0; TIMSK0=0; say("fast ovf",o); say("compa",a); say("compb",b);
  o=a=b=0; TCCR0A=1; TCNT0=0; OCR0A=30; OCR0B=99; TIFR0=7; TIMSK0=7; TCCR0B=2; span(10000); TCCR0B=0; TIMSK0=0; say("phase ovf",o); say("compa",a); say("compb",b);
  w=0; TCCR2A=0; TCNT2=0; TIMSK2=1; TCCR2B=3; span(15000); TCCR2B=0; say("timer2 /32 ovf",w);
  TCCR1A=0; TCCR1B=0; TCNT1=0; OCR1A=1000; a=0; TIFR1=0x27; TIMSK1=2; TCCR1B=(1<<WGM12)|1; while(a<5); TCCR1B=0; TIMSK1=0; say("latency below 40",at<40); say("five",a);
  TCCR1B=0; TCNT1=0; ICR1=2999; TCCR1A=2; TCCR1B=0x18|1; TIFR1=1; for(uint8_t i=0;i<3;i++){ while(!(TIFR1&1)); TIFR1=1; } say("icr top",TCNT1<100); TCCR1B=0;
  TCCR1A=0; TCNT1=0x1234; say("tcnt1",TCNT1); OCR1B=0xABCD; say("ocr1b",OCR1B);
  done(); }
