/* tasks.c - two tasks on stacks of their own, changed by PendSV every tick, and a system call.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f103xb.h"
static void put(char c) { __disable_irq(); while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; __enable_irq(); }
static unsigned stacks[2][96]; unsigned *sps[2]; unsigned current; static volatile unsigned ticks, work[2], calls;
void SysTick_Handler(void) { ticks++; SCB->ICSR = SCB_ICSR_PENDSVSET_Msk; }
unsigned *next(unsigned *sp) { sps[current] = sp; current ^= 1; return sps[current]; }
__attribute__((naked)) void PendSV_Handler(void) {
  __asm volatile("mrs r0, psp\n stmdb r0!, {r4-r11}\n push {r3, lr}\n bl next\n pop {r3, lr}\n ldmia r0!, {r4-r11}\n msr psp, r0\n bx lr"); }
void SVC_Handler(void) { unsigned *f = (unsigned *)__get_PSP(); calls++; f[0] = f[0] * 2 + ((unsigned char *)f[6])[-2]; }
static unsigned call(unsigned v) { register unsigned r0 __asm("r0") = v; __asm volatile("svc 7" : "+r"(r0)); return r0; }
static void one(void) { for (;;) { work[0]++; if (call(work[0]) != work[0] * 2 + 7) put('X'); } }
static void two(void) {
  while (ticks < 12) { work[1]++; __asm volatile("nop\n nop"); }
  put(work[0] > 20 ? 'a' : '!'); put(work[1] > 20 ? 'b' : '!'); put(calls == work[0] || calls + 1 == work[0] ? 'c' : '!'); put('\n');
  while (!(USART1->SR & USART_SR_TC)) ;
  __disable_irq(); for (;;) ;
}
static unsigned *task(int i, void (*f)(void)) { unsigned *s = &stacks[i][96]; *--s = 0x01000000; *--s = (unsigned)f; *--s = 0xFFFFFFFF; for (int k = 0; k < 13; k++) *--s = k; return s; }
int main(void) {
  RCC->APB2ENR |= RCC_APB2ENR_USART1EN | RCC_APB2ENR_IOPAEN; GPIOA->CRH = 0x444444B4; USART1->BRR = 69; USART1->CR1 = USART_CR1_UE | USART_CR1_TE;
  sps[0] = task(0, one); sps[1] = task(1, two); NVIC_SetPriority(PendSV_IRQn, 15); NVIC_SetPriority(SysTick_IRQn, 15);
  SysTick->LOAD = 1999; SysTick->VAL = 0; SysTick->CTRL = 7;
  __set_PSP((unsigned)(sps[0] + 16)); __set_CONTROL(2); __ISB(); one();
}
