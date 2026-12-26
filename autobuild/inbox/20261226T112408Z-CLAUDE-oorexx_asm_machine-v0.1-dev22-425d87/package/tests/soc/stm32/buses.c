/* buses.c - a small controller on two buses: it reads a temperature by I2C, keeps a count in an EEPROM, and tells it on CAN when asked.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f103xb.h"
static void put(char c) { while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; }
static void text(const char *s) { while (*s) put(*s++); }
static void hex(unsigned n, int w) { for (int i = 4 * w - 4; i >= 0; i -= 4) put("0123456789ABCDEF"[n >> i & 15]); }
static int address(unsigned a) {                     /* start and address; 0 when nobody answers */
  I2C1->CR1 |= I2C_CR1_START; while (!(I2C1->SR1 & I2C_SR1_SB)) ; I2C1->DR = a;
  for (;;) { unsigned s = I2C1->SR1; if (s & I2C_SR1_ADDR) return 1; if (s & I2C_SR1_AF) { I2C1->SR1 = ~I2C_SR1_AF; I2C1->CR1 |= I2C_CR1_STOP; return 0; } }
}
static int transfer(unsigned dev, const unsigned char *w, int nw, unsigned char *r, int nr) {
  if (nw) {
    if (!address(dev << 1)) return 0;
    (void)I2C1->SR2; while (nw--) { while (!(I2C1->SR1 & I2C_SR1_TXE)) ; I2C1->DR = *w++; } while (!(I2C1->SR1 & I2C_SR1_BTF)) ;
  }
  if (nr) {
    I2C1->CR1 |= I2C_CR1_ACK; if (!address(dev << 1 | 1)) return 0;
    if (nr == 1) { I2C1->CR1 &= ~I2C_CR1_ACK; (void)I2C1->SR2; I2C1->CR1 |= I2C_CR1_STOP; }
    else (void)I2C1->SR2;
    while (nr) { while (!(I2C1->SR1 & I2C_SR1_RXNE)) ; if (nr == 2) { I2C1->CR1 &= ~I2C_CR1_ACK; I2C1->CR1 |= I2C_CR1_STOP; } *r++ = I2C1->DR; nr--; }
  } else I2C1->CR1 |= I2C_CR1_STOP;
  while (I2C1->SR2 & I2C_SR2_BUSY) ;
  return 1;
}
static volatile int asked, ended;
void USB_LP_CAN1_RX0_IRQHandler(void) { if (CAN1->sFIFOMailBox[0].RIR >> 21 == 0x101) ended = 1; else asked++; CAN1->RF0R = CAN_RF0R_RFOM0; }
int main(void) {
  RCC->APB2ENR = RCC_APB2ENR_USART1EN | RCC_APB2ENR_IOPAEN | RCC_APB2ENR_IOPBEN; RCC->APB1ENR = RCC_APB1ENR_I2C1EN | RCC_APB1ENR_CAN1EN;
  GPIOA->CRH = 0x444B44B4; GPIOB->CRL = 0xFF444444; USART1->BRR = 69; USART1->CR1 = USART_CR1_UE | USART_CR1_TE;
  I2C1->CR2 = 8; I2C1->CCR = 40; I2C1->TRISE = 9; I2C1->CR1 = I2C_CR1_PE;
  CAN1->MCR = CAN_MCR_INRQ | CAN_MCR_ABOM; while (!(CAN1->MSR & CAN_MSR_INAK)) ; CAN1->BTR = 12 << 16 | 1 << 20 | 1;       /* 8 MHz / 2 / 16 = 250 kbit/s */
  CAN1->sFilterRegister[0].FR1 = 0x100 << 21; CAN1->sFilterRegister[0].FR2 = 0x7FE << 21; CAN1->FS1R = 1; CAN1->FA1R = 1; CAN1->FMR = 0;     /* 100 and 101 */
  CAN1->IER = CAN_IER_FMPIE0; NVIC_EnableIRQ(USB_LP_CAN1_RX0_IRQn); CAN1->MCR = CAN_MCR_ABOM; while (CAN1->MSR & CAN_MSR_INAK) ;
  while (!ended) {
    __WFI(); if (!asked) continue; asked--;
    unsigned char reg = 0, t[2] = {0x80, 0}, at[4] = {0, 0x10}, count = 0; int ok = transfer(0x48, &reg, 1, t, 2);
    if (transfer(0x50, at, 2, &count, 1)) { at[2] = ++count; transfer(0x50, at, 3, 0, 0); }
    hex(t[0] << 8 | t[1], 4); put(ok ? ' ' : '?'); hex(count, 2); put('\n');
    while (!(CAN1->TSR & CAN_TSR_TME0)) ;
    CAN1->sTxMailBox[0].TDTR = 4; CAN1->sTxMailBox[0].TDLR = ok | t[0] << 8 | t[1] << 16 | (unsigned)count << 24; CAN1->sTxMailBox[0].TIR = 0x200 << 21 | 1;
  }
  text("end\n"); while (!(USART1->SR & USART_SR_TC)) ;
  return 0;
}
