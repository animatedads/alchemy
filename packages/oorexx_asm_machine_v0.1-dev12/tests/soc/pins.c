/* pins.c - inputs, pull-ups, pin interrupts, capture; the stimuli are in pins.stimuli */
#include "check.h"
#include <util/delay.h>
static volatile uint8_t i0,i1,pc; static volatile uint16_t c[4]; static volatile uint8_t n;
ISR(INT0_vect){ i0++; } ISR(INT1_vect){ i1++; } ISR(PCINT0_vect){ pc++; } ISR(TIMER1_CAPT_vect){ if(n<4) c[n]=ICR1; n++; }
#ifdef __AVR_ATmega2560__
#define CAP 4
#else
#define CAP 0
#endif
int main(void){ start();
  DDRB=1<<5; PORTB=1<<4|1<<5; _delay_us(1); say("pinb pull-up and output",PINB&0x30);
  PINB=1<<5; _delay_us(1); say("turned",PINB>>5&1);
  EICRA=1<<ISC01|1<<ISC10; EIMSK=3; PCICR=1; PCMSK0=1<<2; TCCR1A=0; TCCR1B=1<<ICES1|1<<CS11; TIMSK1=1<<ICIE1; sei();
  while(n<4); cli();
  say("int0 falling",i0); say("int1 any",i1); say("pin changes",pc); say("captures",n);
  say("period 1",(c[1]-c[0])); say("period 2",(c[2]-c[1])); say("period 3",(c[3]-c[2]));
  done(); }
