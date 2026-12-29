/* control.c - a small controller on an ATmega328P: every 10 ms it reads a temperature sensor on ADC2, works out the heater
 * power (proportional and integral), and sets it as PWM on PD6.  PD2 is the emergency stop.
 *   avr-gcc -mmcu=atmega328p -Os -o control.elf control.c
 *   rexx asm.rex run control.elf --stimuli examples/control.stimuli
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include <avr/io.h>
#include <avr/interrupt.h>
#include <avr/sleep.h>
#include <avr/wdt.h>
static volatile uint8_t due, stopped;
ISR(TIMER1_COMPA_vect){ due=1; }
ISR(INT0_vect){ stopped=1; OCR0A=0; TCCR0A=3; PORTD&=~(1<<6); }
static void put(char c){ while(!(UCSR0A&(1<<UDRE0))); UDR0=c; }
static void num(uint16_t v){ char b[6]; uint8_t i=0; do b[i++]='0'+v%10; while(v/=10); while(i) put(b[--i]); }
int main(void){
  int32_t sum=0; const int16_t wanted=600;
  UBRR0=0; UCSR0B=1<<TXEN0;
  DDRD=1<<6; PORTD=1<<2; EICRA=1<<ISC01; EIMSK=1<<INT0;
  TCCR0A=1<<COM0A1|1<<WGM01|1<<WGM00; TCCR0B=1<<CS01|1<<CS00;
  OCR1A=19999; TCCR1B=1<<WGM12|1<<CS11; TIMSK1=1<<OCIE1A;
  ADMUX=1<<REFS0|2; ADCSRA=1<<ADEN|7;
  wdt_enable(WDTO_30MS); set_sleep_mode(SLEEP_MODE_IDLE); sei();
  for(uint8_t n=0;n<12;){
    sleep_mode(); if(!due) continue; due=0; wdt_reset(); n++;
    ADCSRA|=1<<ADSC; while(ADCSRA&(1<<ADSC));
    int16_t e=wanted-(int16_t)ADC; sum+=e; if(sum>4000) sum=4000; if(sum<0) sum=0;
    int32_t p=e/2+sum/16; if(p<0) p=0; if(p>255) p=255;
    cli(); if(!stopped) OCR0A=p; sei();
    num(ADC); put(' '); num(stopped?0:p); put('\n');
  }
  while(!(UCSR0A&(1<<UDRE0)));
  cli(); wdt_disable(); return stopped;
}
