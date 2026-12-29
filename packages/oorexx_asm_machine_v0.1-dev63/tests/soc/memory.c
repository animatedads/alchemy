/* memory.c - EEPROM, SPI as master, variables with values, sleep until the watchdog calls */
#include "check.h"
static uint16_t table[4]={11,222,3333,44444}; static volatile uint8_t dog;
ISR(WDT_vect){ dog++; }
int main(void){ start(); uint32_t s=0; for(uint8_t i=0;i<4;i++) s+=table[i]; say("sum of the table",s);
  eeprom_write_byte((uint8_t*)5,77); eeprom_write_word((uint16_t*)100,54321); say("eeprom",eeprom_read_byte((uint8_t*)5)); say("eeprom word",eeprom_read_word((uint16_t*)100)); say("empty",eeprom_read_byte((uint8_t*)6));
  DDRB=0x2F; SPCR=1<<SPE|1<<MSTR; SPDR=0xA5; while(!(SPSR&(1<<SPIF))); (void)SPDR; say("flag gone after reading",SPSR>>7);
  cli(); wdt_reset(); WDTCSR=1<<WDCE|1<<WDE; WDTCSR=1<<WDIE; sei(); set_sleep_mode(SLEEP_MODE_PWR_DOWN); while(dog<2) sleep_mode(); say("dog",dog);
  done(); }
