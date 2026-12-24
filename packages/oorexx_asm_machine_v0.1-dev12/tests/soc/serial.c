/* serial.c - the serial port with interrupts in both directions */
#include "check.h"
static volatile char q[32]; static volatile uint8_t in,out; static volatile uint16_t tx;
ISR(USART_RX_vect){ q[in++&31]=UDR0; } ISR(USART_TX_vect){ tx++; }
int main(void){ start(); UCSR0B|=1<<RXEN0|1<<RXCIE0|1<<TXCIE0; sei();
  uint8_t lines=0; uint16_t sum=0;
  while(lines<2){ while(in==out); char c=q[out++&31]; sum+=c; chr(c>='a'&&c<='z'?c-32:c); if(c=='\n') lines++; }
  say("sum",sum); say("got",in);
  uint16_t t; UCSR0B=1<<TXEN0; UCSR0A|=1<<TXC0; chr('.'); while(!(UCSR0A&(1<<TXC0))); TCCR1A=0; TCNT1=0; UBRR0=103; UCSR0B=1<<TXEN0; UCSR0A|=1<<TXC0; TCCR1B=1; UDR0='x'; while(!(UCSR0A&(1<<TXC0))); t=TCNT1; TCCR1B=0; UBRR0=0; say("one character at 9600",(t+80)/160);
  done(); }
