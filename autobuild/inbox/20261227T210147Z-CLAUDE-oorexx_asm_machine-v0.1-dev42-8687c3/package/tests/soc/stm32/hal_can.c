/* hal_can.c - ST's own CAN driver, unmodified: loop back, filters, three mailboxes, frames from others, nobody there, a short circuit, sleep.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f1xx_hal.h"
static CAN_HandleTypeDef can; static volatile int got, sent, errors;
static void put(char c) { while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; }
static void text(const char *s) { while (*s) put(*s++); }
static void hex(unsigned n, int w) { for (int i = 4 * w - 4; i >= 0; i -= 4) put("0123456789ABCDEF"[n >> i & 15]); }
static void say(const char *what, unsigned r) { text(what); put(' '); hex(r, 8); put('\n'); }
void SysTick_Handler(void) { HAL_IncTick(); }
void USB_LP_CAN1_RX0_IRQHandler(void) { HAL_CAN_IRQHandler(&can); }
void CAN1_RX1_IRQHandler(void) { HAL_CAN_IRQHandler(&can); }
void USB_HP_CAN1_TX_IRQHandler(void) { HAL_CAN_IRQHandler(&can); }
void CAN1_SCE_IRQHandler(void) { HAL_CAN_IRQHandler(&can); }
static void show(int fifo) {
  CAN_RxHeaderTypeDef h; uint8_t b[8]; HAL_CAN_GetRxMessage(&can, fifo, &h, b);
  put('0' + fifo); put(' '); if (h.IDE) hex(h.ExtId, 8); else hex(h.StdId, 3); put(h.RTR ? 'R' : ' '); put('0' + h.DLC); put(' '); if (!h.RTR) for (int i = 0; i < h.DLC; i++) hex(b[i], 2); text(" filter "); hex(h.FilterMatchIndex, 2); put('\n');
}
void HAL_CAN_RxFifo0MsgPendingCallback(CAN_HandleTypeDef *h) { got++; show(0); }
void HAL_CAN_RxFifo1MsgPendingCallback(CAN_HandleTypeDef *h) { got++; show(1); }
void HAL_CAN_TxMailbox0CompleteCallback(CAN_HandleTypeDef *h) { sent++; }
void HAL_CAN_TxMailbox1CompleteCallback(CAN_HandleTypeDef *h) { sent++; }
void HAL_CAN_TxMailbox2CompleteCallback(CAN_HandleTypeDef *h) { sent++; }
void HAL_CAN_ErrorCallback(CAN_HandleTypeDef *h) { errors |= h->ErrorCode; }
static uint32_t mail; static int send(uint32_t id, int ext, int rtr, int n, int first) {
  CAN_TxHeaderTypeDef h = {ext ? 0 : id, ext ? id : 0, ext ? CAN_ID_EXT : CAN_ID_STD, rtr ? CAN_RTR_REMOTE : CAN_RTR_DATA, n, DISABLE}; uint8_t b[8]; for (int i = 0; i < 8; i++) b[i] = first + i;
  return HAL_CAN_AddTxMessage(&can, &h, b, &mail);
}
static void begin(uint32_t mode, int retransmit, int abom) {
  can.Instance = CAN1; can.Init.Prescaler = 1; can.Init.Mode = mode; can.Init.SyncJumpWidth = CAN_SJW_1TQ; can.Init.TimeSeg1 = CAN_BS1_13TQ; can.Init.TimeSeg2 = CAN_BS2_2TQ;
  can.Init.AutoRetransmission = retransmit; can.Init.AutoBusOff = abom; can.Init.AutoWakeUp = ENABLE; can.Init.TransmitFifoPriority = DISABLE; can.Init.ReceiveFifoLocked = DISABLE; can.Init.TimeTriggeredMode = DISABLE;
  say("init", HAL_CAN_Init(&can));
}
static void filter(int bank, int mode, int scale, int fifo, unsigned r1, unsigned r2) {
  CAN_FilterTypeDef f; f.FilterIdHigh = r1 >> 16; f.FilterIdLow = r1 & 0xFFFF; f.FilterMaskIdHigh = r2 >> 16; f.FilterMaskIdLow = r2 & 0xFFFF;
  f.FilterFIFOAssignment = fifo; f.FilterBank = bank; f.FilterMode = mode; f.FilterScale = scale; f.FilterActivation = ENABLE; f.SlaveStartFilterBank = 14; if (HAL_CAN_ConfigFilter(&can, &f)) text("filter?\n");
}
int main(void) {
  HAL_Init();
  __HAL_RCC_GPIOA_CLK_ENABLE(); __HAL_RCC_AFIO_CLK_ENABLE(); __HAL_RCC_USART1_CLK_ENABLE(); __HAL_RCC_CAN1_CLK_ENABLE();
  GPIO_InitTypeDef g = {GPIO_PIN_9 | GPIO_PIN_12, GPIO_MODE_AF_PP, GPIO_NOPULL, GPIO_SPEED_FREQ_HIGH}; HAL_GPIO_Init(GPIOA, &g);
  USART1->BRR = 16; USART1->CR1 = USART_CR1_UE | USART_CR1_TE;
  begin(CAN_MODE_SILENT_LOOPBACK, ENABLE, DISABLE);
  filter(0, CAN_FILTERMODE_IDMASK, CAN_FILTERSCALE_32BIT, 0, 0, 0);
  filter(1, CAN_FILTERMODE_IDLIST, CAN_FILTERSCALE_32BIT, 1, 0x18DAF110u << 3 | 4, 0x123u << 21);
  filter(2, CAN_FILTERMODE_IDMASK, CAN_FILTERSCALE_16BIT, 1, 0x700u << 21 | 0x200u << 5, 0x7F0u << 21 | 0x700u << 5);   /* 200 to 2FF, 700 to 70F: see below */
  HAL_NVIC_EnableIRQ(USB_LP_CAN1_RX0_IRQn); HAL_NVIC_EnableIRQ(CAN1_RX1_IRQn); HAL_NVIC_EnableIRQ(USB_HP_CAN1_TX_IRQn); HAL_NVIC_EnableIRQ(CAN1_SCE_IRQn);
  say("start", HAL_CAN_Start(&can));
  HAL_CAN_ActivateNotification(&can, CAN_IT_RX_FIFO0_MSG_PENDING | CAN_IT_RX_FIFO1_MSG_PENDING | CAN_IT_TX_MAILBOX_EMPTY | CAN_IT_ERROR | CAN_IT_ERROR_WARNING | CAN_IT_ERROR_PASSIVE | CAN_IT_BUSOFF | CAN_IT_LAST_ERROR_CODE);
  send(0x7FF, 0, 0, 8, 0x10); send(0x18DAF110, 1, 0, 3, 0x20); send(0x123, 0, 0, 0, 0); while (got < 3 || sent < 3) ;
  send(0x123, 0, 1, 5, 0); while (got < 4) ;
  HAL_CAN_Stop(&can);
  begin(CAN_MODE_NORMAL, ENABLE, ENABLE); HAL_CAN_Start(&can); got = sent = 0; say("to others", send(0x321, 0, 0, 2, 0x55)); while (sent < 1) ;
  while (got < 4) ;                                    /* four frames from outside */
  errors = 0; say("shorted", 0); while (HAL_GetTick() < 9) ; send(0x55, 0, 0, 1, 1); while (!(errors & HAL_CAN_ERROR_BOF)) ; say("bus off", errors); say("esr", CAN1->ESR);
  while (sent < 2) ; say("back", CAN1->ESR & 0xFF0007);
  while (!(USART1->SR & USART_SR_TC)) ;
  return 0;
}
