/* analog.c - conversions on several channels, left adjusted, free running, started by a timer */
#include "check.h"
static volatile uint8_t n; static volatile uint16_t last;
ISR(ADC_vect){ last=ADC; n++; }
static uint16_t one(uint8_t c){ ADMUX=1<<REFS0|c; ADCSRA|=1<<ADSC; while(ADCSRA&(1<<ADSC)); return ADC; }
int main(void){ start(); ADCSRA=1<<ADEN|7; one(0);
  for(uint8_t c=0;c<4;c++) say("channel",one(c));
  ADMUX=1<<REFS0|1<<ADLAR|1; ADCSRA|=1<<ADSC; while(ADCSRA&(1<<ADSC)); say("high byte",ADCH);
  ADMUX=1<<REFS0|2; ADCSRB=0; ADCSRA=1<<ADEN|1<<ADSC|1<<ADATE|1<<ADIE|7; sei(); while(n<5); ADCSRA=1<<ADEN|7; say("free running",last);
  TCCR1A=0; TCNT1=0; TCCR1B=1; ADCSRA=1<<ADEN|1<<ADIF|5; one(3); uint16_t t=TCNT1; TCCR1B=0; say("13 clocks of 32",t>=13*32&&t<13*32+90);
  done(); }
