/* check.h - a serial port at 1 Mbaud and numbers on it, without a library.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include <avr/io.h>
#include <avr/interrupt.h>
#include <avr/sleep.h>
#include <avr/wdt.h>
#include <avr/eeprom.h>
#ifndef UDRE0
#error
#endif
#ifdef __AVR_ATmega2560__
#define USART_RX_vect USART0_RX_vect
#define USART_TX_vect USART0_TX_vect
#define USART_UDRE_vect USART0_UDRE_vect
#endif
static void chr(char c){ while(!(UCSR0A&(1<<UDRE0))); UDR0=c; }
static void txt(const char*s){ while(*s) chr(*s++); }
static void num(uint32_t v){ char b[11]; uint8_t i=0; do b[i++]='0'+v%10; while(v/=10); while(i) chr(b[--i]); }
static void say(const char*s,uint32_t v){ txt(s); chr(' '); num(v); chr('\n'); }
static void start(void){ UBRR0=0; UCSR0B=1<<TXEN0; }
static void done(void){ UCSR0A|=1<<TXC0; chr('.'); while(!(UCSR0A&(1<<TXC0))); cli(); for(;;) __asm__ volatile("rjmp .-2"); }
