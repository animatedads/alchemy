#include "stm32f103xb.h"
static volatile unsigned ticks; static int table[4] = {3, 1, 4, 1};
void SysTick_Handler(void) { ticks++; }
static void put(char c) { while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; }
static void text(const char *s) { while (*s) put(*s++); }
static void num(unsigned n) { char b[12]; int i = 0; do b[i++] = '0' + n % 10; while (n /= 10); while (i) put(b[--i]); }
int main(void) {
  FLASH->ACR = FLASH_ACR_PRFTBE | 2;
  RCC->CR |= RCC_CR_HSEON; while (!(RCC->CR & RCC_CR_HSERDY)) ;
  RCC->CFGR = RCC_CFGR_PLLSRC | RCC_CFGR_PLLMULL9 | RCC_CFGR_PPRE1_DIV2 | RCC_CFGR_ADCPRE_DIV6;
  RCC->CR |= RCC_CR_PLLON; while (!(RCC->CR & RCC_CR_PLLRDY)) ;
  RCC->CFGR |= RCC_CFGR_SW_PLL; while ((RCC->CFGR & RCC_CFGR_SWS) != RCC_CFGR_SWS_PLL) ;
  RCC->APB2ENR |= RCC_APB2ENR_USART1EN | RCC_APB2ENR_IOPAEN;
  GPIOA->CRH = (GPIOA->CRH & ~0xF0) | 0xB0;
  USART1->BRR = 72000000 / 115200; USART1->CR1 = USART_CR1_UE | USART_CR1_TE;
  SysTick_Config(7200);
  text("Hello\r\n"); num(table[0] * 1000 + table[2]); put('\n');
  while (ticks < 12) __WFI();
  num(ticks); put('\n');
  while (!(USART1->SR & USART_SR_TC)) ;
  return 0;
}
