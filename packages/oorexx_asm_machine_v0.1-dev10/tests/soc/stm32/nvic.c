/* nvic.c - interrupts of the Cortex-M3 against each other: random priorities, groups, masks and pending bits; every handler writes down its
 * number, the stack and what it finds.  Runs on oorexx_asm_machine and on QEMU (stm32vldiscovery).  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f103xb.h"
static unsigned seed = SEED; static volatile unsigned hash = 1, deep, most, count;
static unsigned rnd(unsigned n) { seed = seed * 1103515245u + 12345u; return (seed >> 16) % n; }
static void put(char c) { while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; }
static void hex(unsigned n) { for (int i = 28; i >= 0; i -= 4) put("0123456789ABCDEF"[n >> i & 15]); put(' '); }
static void note(unsigned v) { __disable_irq(); hash = (hash ^ v) * 16777619u; __enable_irq(); }
static const unsigned char irqs[8] = {6, 7, 8, 23, 28, 29, 37, 40};
void any(void) {
  unsigned v = __get_IPSR(), d = ++deep; if (d > most) most = d;
  count++; note(v); note(d); note(SCB->ICSR & 0x1FF); note(NVIC->IABR[0]); note(NVIC->IABR[1]); note(SCB->SHCSR & 0xF80);
  if (count < 1500 && rnd(3) == 0) { unsigned i = irqs[rnd(8)]; if (rnd(2)) NVIC_SetPendingIRQ(i); else NVIC->STIR = i; __DSB(); __ISB(); note(0x55); }
  if (rnd(8) == 0) { SCB->ICSR = SCB_ICSR_PENDSVSET_Msk; __DSB(); __ISB(); }
  if (rnd(9) == 0) { SCB->ICSR = SCB_ICSR_PENDSTSET_Msk; __DSB(); __ISB(); }
  note(v + 256); deep--;
}
#define A(n) void n(void) __attribute__((alias("any")));
A(EXTI0_IRQHandler) A(EXTI1_IRQHandler) A(EXTI2_IRQHandler) A(EXTI9_5_IRQHandler) A(TIM2_IRQHandler) A(TIM3_IRQHandler) A(USART1_IRQHandler) A(EXTI15_10_IRQHandler)
A(PendSV_Handler) A(SysTick_Handler) A(SVC_Handler)
int main(void) {
  RCC->APB2ENR |= RCC_APB2ENR_USART1EN | RCC_APB2ENR_IOPAEN; GPIOA->CRH = 0x444444B4; USART1->BRR = 69; USART1->CR1 = USART_CR1_UE | USART_CR1_TE;
  for (int i = 0; i < ROUNDS; i++) {
    switch (rnd(12)) {
      case 0: NVIC_EnableIRQ(irqs[rnd(8)]); break;
      case 1: NVIC_DisableIRQ(irqs[rnd(8)]); break;
      case 2: case 3: NVIC_SetPriority(irqs[rnd(8)], rnd(16)); break;
      case 4: NVIC_SetPriority(rnd(2) ? PendSV_IRQn : SysTick_IRQn, rnd(16)); break;
      case 5: if (rnd(3) == 0) NVIC_SetPriorityGrouping(3 + rnd(5)); break;
      case 6: __set_BASEPRI(rnd(2) ? 0 : rnd(16) << 4); __ISB(); break;
      case 7: __disable_irq(); for (int k = rnd(4); k >= 0; k--) NVIC_SetPendingIRQ(irqs[rnd(8)]);
              if (rnd(2)) { NVIC_ClearPendingIRQ(irqs[rnd(8)]); }
              note(NVIC->ISPR[0]); __disable_irq(); note(SCB->ICSR >> 12 & 0x1FF); break;
      case 8: SCB->ICSR = rnd(2) ? SCB_ICSR_PENDSVSET_Msk : SCB_ICSR_PENDSTSET_Msk; __DSB(); __ISB(); break;
      case 9: if (__get_BASEPRI() == 0) __asm volatile("svc 0"); break;
      default: NVIC->STIR = irqs[rnd(8)]; __DSB(); __ISB();
    }
    note(0x1000 + i);
    if (i % 100 == 99) { hex(hash); hex(count); hex(most); put('\n'); }
  }
  while (!(USART1->SR & USART_SR_TC)) ;
  return 0;
}
