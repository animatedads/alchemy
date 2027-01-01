/* pwm.c - outputs of the timers on their pins, watched from outside */
#include "check.h"
#ifdef __AVR_ATmega2560__
#define OUT() DDRB=0xF0
#else
#define OUT() DDRB=0x0E; DDRD=0x68
#endif
static void rest(uint16_t n){ uint8_t t=0; TCNT1=0; (void)t; for(uint16_t i=0;i<n;i++) __asm__ volatile("nop"); }
int main(void){ start(); OUT();
  OCR2A=60; TCCR2A=0x83; TCCR2B=2; rest(1300); OCR2A=200; rest(1300); TCCR2B=0; TCCR2A=0;
  OCR2A=100; TCNT2=0; TCCR2A=0x81; TCCR2B=2; rest(1300); TCCR2B=0; TCCR2A=0;
  OCR2A=40; TCNT2=0; TCCR2A=0x42; TCCR2B=2; rest(900); TCCR2B=0; TCCR2A=0;
  ICR1=499; OCR1A=125; OCR1B=375; TCCR1A=0xA2; TCCR1B=0x19; rest(1300); TCCR1B=0; TCCR1A=0;
  done(); }
