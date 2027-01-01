/* start.c - vector table and start of a program for the STM32F103.  Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f103xb.h"
extern unsigned _data_start, _data, _edata, _bss, _ebss, _stack;
int main(void);
void Default_Handler(void) { __asm volatile("bkpt 1"); }
void Reset_Handler(void) {
  for (unsigned *a = &_data_start, *b = &_data; b < &_edata;) *b++ = *a++;
  for (unsigned *b = &_bss; b < &_ebss;) *b++ = 0;
  main();
  __disable_irq();
  for (;;) ;
}
#define H(n) void n(void) __attribute__((weak, alias("Default_Handler")));
H(NMI_Handler) H(HardFault_Handler) H(SVC_Handler) H(PendSV_Handler) H(SysTick_Handler)
H(EXTI0_IRQHandler) H(EXTI1_IRQHandler) H(EXTI2_IRQHandler) H(EXTI3_IRQHandler) H(EXTI4_IRQHandler)
H(DMA1_Channel1_IRQHandler) H(DMA1_Channel2_IRQHandler) H(DMA1_Channel3_IRQHandler) H(DMA1_Channel4_IRQHandler) H(DMA1_Channel5_IRQHandler)
H(DMA1_Channel6_IRQHandler) H(DMA1_Channel7_IRQHandler) H(ADC1_2_IRQHandler) H(EXTI9_5_IRQHandler) H(TIM1_BRK_IRQHandler) H(TIM1_UP_IRQHandler)
H(TIM1_TRG_COM_IRQHandler) H(TIM1_CC_IRQHandler) H(TIM2_IRQHandler) H(TIM3_IRQHandler) H(TIM4_IRQHandler) H(SPI1_IRQHandler) H(SPI2_IRQHandler)
H(I2C1_EV_IRQHandler) H(I2C1_ER_IRQHandler) H(USB_HP_CAN1_TX_IRQHandler) H(USB_LP_CAN1_RX0_IRQHandler) H(CAN1_RX1_IRQHandler) H(CAN1_SCE_IRQHandler) H(USART1_IRQHandler) H(USART2_IRQHandler) H(USART3_IRQHandler) H(EXTI15_10_IRQHandler)
#define V(i, n) [16 + i] = n,
__attribute__((section(".vectors"), used)) void *const vectors[16 + 43] = {
  &_stack, Reset_Handler, NMI_Handler, HardFault_Handler, [11] = SVC_Handler, [14] = PendSV_Handler, [15] = SysTick_Handler,
  V(6, EXTI0_IRQHandler) V(7, EXTI1_IRQHandler) V(8, EXTI2_IRQHandler) V(9, EXTI3_IRQHandler) V(10, EXTI4_IRQHandler)
  V(11, DMA1_Channel1_IRQHandler) V(12, DMA1_Channel2_IRQHandler) V(13, DMA1_Channel3_IRQHandler) V(14, DMA1_Channel4_IRQHandler)
  V(15, DMA1_Channel5_IRQHandler) V(16, DMA1_Channel6_IRQHandler) V(17, DMA1_Channel7_IRQHandler) V(18, ADC1_2_IRQHandler)
  V(23, EXTI9_5_IRQHandler) V(24, TIM1_BRK_IRQHandler) V(25, TIM1_UP_IRQHandler) V(26, TIM1_TRG_COM_IRQHandler) V(27, TIM1_CC_IRQHandler)
  V(28, TIM2_IRQHandler) V(29, TIM3_IRQHandler) V(30, TIM4_IRQHandler) V(35, SPI1_IRQHandler) V(36, SPI2_IRQHandler)
  V(19, USB_HP_CAN1_TX_IRQHandler) V(20, USB_LP_CAN1_RX0_IRQHandler) V(21, CAN1_RX1_IRQHandler) V(22, CAN1_SCE_IRQHandler) V(31, I2C1_EV_IRQHandler) V(32, I2C1_ER_IRQHandler)
  V(37, USART1_IRQHandler) V(38, USART2_IRQHandler) V(39, USART3_IRQHandler) V(40, EXTI15_10_IRQHandler)
};
