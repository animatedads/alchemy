/* timers.c - what the timers of an STM32 do in control systems: three pairs with dead time, PWM, measuring a pulse, an encoder, a one-shot,
 * two timers in a row, an emergency stop.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f103xb.h"
static void put(char c) { while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; }
static void text(const char *s) { while (*s) put(*s++); }
static void num(int n) { char b[12]; int i = 0; if (n < 0) { put('-'); n = -n; } do b[i++] = '0' + n % 10; while (n /= 10); while (i) put(b[--i]); put(' '); }
static volatile int ups, brk;
void TIM1_UP_IRQHandler(void) { TIM1->SR = ~TIM_SR_UIF; ups++; }
void TIM1_BRK_IRQHandler(void) { TIM1->SR = ~TIM_SR_BIF; brk++; }
static void wait(unsigned n) { unsigned t = DWT->CYCCNT; while (DWT->CYCCNT - t < n) ; }
int main(void) {
  RCC->APB2ENR = RCC_APB2ENR_USART1EN | RCC_APB2ENR_IOPAEN | RCC_APB2ENR_IOPBEN | RCC_APB2ENR_TIM1EN | RCC_APB2ENR_AFIOEN;
  RCC->APB1ENR = RCC_APB1ENR_TIM2EN | RCC_APB1ENR_TIM3EN | RCC_APB1ENR_TIM4EN;
  CoreDebug->DEMCR |= CoreDebug_DEMCR_TRCENA_Msk; DWT->CTRL |= 1;
  GPIOA->CRH = 0x44444BBB; GPIOB->CRH = 0xBBB44444; GPIOA->CRL = 0xBB444444;     /* PA8 PA9 PA10 and PB13-15 of TIM1; PA6 PA7 of TIM3 */
  USART1->BRR = 16; USART1->CR1 = USART_CR1_UE | USART_CR1_TE;
  /* three pairs, centred, 1000 clocks a round, 20 clocks of dead time */
  TIM1->ARR = 500; TIM1->CCR1 = 125; TIM1->CCR2 = 250; TIM1->CCR3 = 400;
  TIM1->CCMR1 = 6 << 4 | 8 | 6 << 12 | 0x800; TIM1->CCMR2 = 6 << 4 | 8;
  TIM1->CCER = 0x545;                            /* of pair 2 only PB14: PA9 belongs to the USART */ TIM1->BDTR = TIM_BDTR_MOE | TIM_BDTR_BKE | TIM_BDTR_BKP | 20; TIM1->RCR = 1;
  TIM1->EGR = 1; TIM1->SR = 0; TIM1->DIER = TIM_DIER_UIE | TIM_DIER_BIE; NVIC_EnableIRQ(TIM1_UP_IRQn); NVIC_EnableIRQ(TIM1_BRK_IRQn);
  TIM1->CR1 = 1 << 5 | TIM_CR1_ARPE | 1;
  /* two PWMs on the edge: 30 and 75 of 100, a prescaler of 4 */
  TIM3->PSC = 3; TIM3->ARR = 99; TIM3->CCR1 = 30; TIM3->CCR2 = 25; TIM3->CCMR1 = 6 << 4 | 8 | 7 << 12 | 0x800; TIM3->CCER = 0x11; TIM3->EGR = 1; TIM3->CR1 = TIM_CR1_ARPE | 1;
  wait(3000); num(ups); num(TIM1->CNT <= 500); text("\r\n");
  /* TIM2 measures the signal on PA0: period in CCR1, high time in CCR2 */
  TIM2->CCMR1 = 1 | 2 << 8; TIM2->CCER = 1 | 0x30; TIM2->SMCR = 5 << 4 | 4; TIM2->CR1 = 1;
  while (!(TIM2->SR & TIM_SR_CC1IF)) ; TIM2->SR = 0;
  while (!(TIM2->SR & TIM_SR_CC1IF)) ; num(TIM2->CCR1); num(TIM2->CCR2); text("captured\r\n");
  /* TIM4 follows an encoder on PB6 and PB7 */
  TIM4->CCMR1 = 0x0101; TIM4->SMCR = 3; TIM4->ARR = 65535; TIM4->CR1 = 1;
  while (DWT->CYCCNT < 60000) ;
  num((short)TIM4->CNT); num(TIM4->CR1 >> 4 & 1); text("encoder\r\n");
  while (DWT->CYCCNT < 80000) ;
  num((short)TIM4->CNT); num(TIM4->CR1 >> 4 & 1); text("encoder\r\n");
  /* TIM3 as clock of TIM2: 32 bits */
  TIM2->CR1 = 0; TIM2->SR = 0; TIM2->CNT = 0; TIM2->CCMR1 = 0; TIM2->CCER = 0; TIM3->CR2 = 2 << 4; TIM2->SMCR = 2 << 4 | 7; TIM2->CR1 = 1;
  unsigned t0 = DWT->CYCCNT; int c0 = TIM2->CNT; wait(4000); num(TIM2->CNT - c0); num((DWT->CYCCNT - t0) / 400 ); text("chained\r\n");
  /* one-shot */
  TIM2->CR1 = 0; TIM2->SMCR = 0; TIM2->PSC = 0; TIM2->ARR = 300; TIM2->EGR = 1; TIM2->SR = 0; TIM2->CR1 = TIM_CR1_OPM | 1;
  wait(500); num(TIM2->CR1 & 1); num(TIM2->CNT); num(TIM2->SR & 1); text("one-shot\r\n");
  while (!brk) ; num(TIM1->BDTR >> 15); num(GPIOB->IDR >> 13 & 1); text("stopped\r\n");
  while (!(USART1->SR & USART_SR_TC)) ;
  return 0;
}
