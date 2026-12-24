/* parts.c - converter, DMA, serial port both ways, SPI, CRC, bit-band, pin interrupt out of Stop, watchdog.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f103xb.h"
static void put(char c) { while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; }
static void text(const char *s) { while (*s) put(*s++); }
static void num(int n) { char b[12]; int i = 0; if (n < 0) { put('-'); n = -n; } do b[i++] = '0' + n % 10; while (n /= 10); while (i) put(b[--i]); put(' '); }
static void hex(unsigned n) { for (int i = 28; i >= 0; i -= 4) put("0123456789ABCDEF"[n >> i & 15]); put(' '); }
static volatile unsigned short samples[6]; static volatile int half, full, inj, woken;
void DMA1_Channel1_IRQHandler(void) { if (DMA1->ISR & DMA_ISR_HTIF1) half++; if (DMA1->ISR & DMA_ISR_TCIF1) full++; DMA1->IFCR = DMA_IFCR_CGIF1; }
void ADC1_2_IRQHandler(void) { ADC1->SR = ~(ADC_SR_JEOC | ADC_SR_EOC); inj = ADC1->JDR1; }
void EXTI15_10_IRQHandler(void) { EXTI->PR = 1 << 13; woken++; }
int main(void) {
  RCC->CFGR = RCC_CFGR_ADCPRE_DIV2;
  RCC->AHBENR |= RCC_AHBENR_DMA1EN | RCC_AHBENR_CRCEN;
  RCC->APB2ENR = RCC_APB2ENR_USART1EN | RCC_APB2ENR_IOPAEN | RCC_APB2ENR_IOPCEN | RCC_APB2ENR_AFIOEN | RCC_APB2ENR_ADC1EN | RCC_APB2ENR_SPI1EN;
  RCC->APB1ENR = RCC_APB1ENR_TIM3EN | RCC_APB1ENR_PWREN;
  GPIOA->CRL = 0xB4B44000; GPIOA->CRH = 0x444448B4 & ~0xF00 | 0x400; USART1->BRR = 69;
  /* echo a line that comes in by DMA and goes out by DMA */
  static char line[16]; DMA1_Channel5->CPAR = (unsigned)&USART1->DR; DMA1_Channel5->CMAR = (unsigned)line; DMA1_Channel5->CNDTR = 6; DMA1_Channel5->CCR = DMA_CCR_MINC | 1;
  USART1->CR3 = USART_CR3_DMAR | USART_CR3_DMAT; USART1->CR1 = USART_CR1_UE | USART_CR1_TE | USART_CR1_RE;
  while (!(DMA1->ISR & DMA_ISR_TCIF5)) ;
  DMA1_Channel4->CPAR = (unsigned)&USART1->DR; DMA1_Channel4->CMAR = (unsigned)line; DMA1_Channel4->CNDTR = 6; DMA1_Channel4->CCR = DMA_CCR_MINC | DMA_CCR_DIR | 1;
  while (!(DMA1->ISR & DMA_ISR_TCIF4)) ; DMA1_Channel4->CCR = 0; USART1->CR3 = 0;
  /* three channels, started by TIM3, round and round into memory */
  ADC1->CR2 = ADC_CR2_ADON; for (volatile int i = 0; i < 4; i++) ;
  ADC1->CR2 |= ADC_CR2_RSTCAL; while (ADC1->CR2 & ADC_CR2_RSTCAL) ; ADC1->CR2 |= ADC_CR2_CAL; while (ADC1->CR2 & ADC_CR2_CAL) ;
  ADC1->SQR1 = 2 << 20; ADC1->SQR3 = 0 | 1 << 5 | 17 << 10; ADC1->SMPR2 = 1; ADC1->CR1 = ADC_CR1_SCAN | ADC_CR1_JEOCIE;
  ADC1->JSQR = 2 << 15; ADC1->JOFR1 = 100;
  DMA1_Channel1->CPAR = (unsigned)&ADC1->DR; DMA1_Channel1->CMAR = (unsigned)samples; DMA1_Channel1->CNDTR = 6;
  DMA1_Channel1->CCR = DMA_CCR_MINC | DMA_CCR_CIRC | DMA_CCR_PSIZE_0 | DMA_CCR_MSIZE_0 | DMA_CCR_HTIE | DMA_CCR_TCIE | 1;
  NVIC_EnableIRQ(DMA1_Channel1_IRQn); NVIC_EnableIRQ(ADC1_2_IRQn);
  ADC1->CR2 = ADC_CR2_ADON | ADC_CR2_DMA | ADC_CR2_EXTTRIG | 4 << 17 | ADC_CR2_TSVREFE | ADC_CR2_JEXTTRIG | 7 << 12;
  TIM3->ARR = 999; TIM3->CR2 = 2 << 4; TIM3->CR1 = 1;
  while (full < 2) __WFI();
  TIM3->CR1 = 0; ADC1->CR2 |= ADC_CR2_JSWSTART; while (!inj) ;
  num(half); num(full); for (int i = 0; i < 6; i++) num(samples[i]); num(inj); text("samples\r\n");
  /* SPI at half the clock */
  SPI1->CR1 = SPI_CR1_MSTR | SPI_CR1_SSM | SPI_CR1_SSI | SPI_CR1_SPE; SPI1->DR = 0x9F; while (!(SPI1->SR & SPI_SR_RXNE)) ; num(SPI1->DR);
  while (SPI1->SR & SPI_SR_BSY) ; num(SPI1->SR); text("spi\r\n");
  CRC->CR = 1; CRC->DR = 0x12345678; hex(CRC->DR); CRC->DR = 0xCAFEBABE; hex(CRC->DR); text("crc\r\n");
  /* one bit at an address of its own: PC13 */
  GPIOC->CRH = 0x44144444 & 0xFF1FFFFF | 0x00100000;
  *(volatile unsigned *)(0x42000000 + ((unsigned)&GPIOC->ODR - 0x40000000) * 32 + 13 * 4) = 1; num(GPIOC->IDR >> 13 & 1);
  static unsigned w; *(volatile unsigned *)(0x22000000 + ((unsigned)&w - 0x20000000) * 32 + 9 * 4) = 1; num(w); text("bits\r\n");
  num(*(unsigned short *)0x1FFFF7E0); text("KB\r\n");
  /* Stop, and a pin that ends it */
  GPIOC->CRH = 0x44444444; AFIO->EXTICR[3] = 2 << 4; EXTI->RTSR = 1 << 13; EXTI->IMR = 1 << 13; NVIC_EnableIRQ(EXTI15_10_IRQn);
  while (!(USART1->SR & USART_SR_TC)) ;
  PWR->CR = PWR_CR_LPDS; SCB->SCR = SCB_SCR_SLEEPDEEP_Msk; __WFI(); SCB->SCR = 0; num(woken); text("woken\r\n");
  while (!(USART1->SR & USART_SR_TC)) ;
  IWDG->KR = 0x5555; IWDG->PR = 0; IWDG->RLR = 20; IWDG->KR = 0xCCCC;
  for (int i = 0; i < 3; i++) { for (volatile int k = 0; k < 150; k++) ; IWDG->KR = 0xAAAA; }
  text("fed\r\n"); for (;;) ;
}
