/* hal_i2c.c - ST's own I2C driver, unmodified, against the devices at the other end: polled, by interrupt, by DMA.
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
#include "stm32f1xx_hal.h"
static I2C_HandleTypeDef i2c; static DMA_HandleTypeDef rx, tx; static volatile int done, failed;
static void put(char c) { while (!(USART1->SR & USART_SR_TXE)) ; USART1->DR = c; }
static void text(const char *s) { while (*s) put(*s++); }
static void hex(unsigned n, int w) { for (int i = 4 * w - 4; i >= 0; i -= 4) put("0123456789ABCDEF"[n >> i & 15]); }
static void bytes(const char *what, int r, const uint8_t *b, int n) { text(what); put(' '); hex(r, 1); put(' '); for (int i = 0; i < n; i++) hex(b[i], 2); put('\n'); }
void SysTick_Handler(void) { HAL_IncTick(); }
void I2C1_EV_IRQHandler(void) { HAL_I2C_EV_IRQHandler(&i2c); }
void I2C1_ER_IRQHandler(void) { HAL_I2C_ER_IRQHandler(&i2c); }
void DMA1_Channel6_IRQHandler(void) { HAL_DMA_IRQHandler(&tx); }
void DMA1_Channel7_IRQHandler(void) { HAL_DMA_IRQHandler(&rx); }
void HAL_I2C_MemRxCpltCallback(I2C_HandleTypeDef *h) { done++; }
void HAL_I2C_MemTxCpltCallback(I2C_HandleTypeDef *h) { done++; }
void HAL_I2C_MasterTxCpltCallback(I2C_HandleTypeDef *h) { done++; }
void HAL_I2C_MasterRxCpltCallback(I2C_HandleTypeDef *h) { done++; }
void HAL_I2C_ErrorCallback(I2C_HandleTypeDef *h) { failed = h->ErrorCode; done++; }
static void dma(DMA_HandleTypeDef *d, DMA_Channel_TypeDef *c, unsigned dir) {
  d->Instance = c; d->Init.Direction = dir; d->Init.PeriphInc = DMA_PINC_DISABLE; d->Init.MemInc = DMA_MINC_ENABLE;
  d->Init.PeriphDataAlignment = DMA_PDATAALIGN_BYTE; d->Init.MemDataAlignment = DMA_MDATAALIGN_BYTE; d->Init.Mode = DMA_NORMAL; d->Init.Priority = DMA_PRIORITY_LOW; HAL_DMA_Init(d);
}
static int waited(void) { while (!done) ; done = 0; int f = failed; failed = 0; return f; }
int main(void) {
  static uint8_t b[16], w[16]; for (int i = 0; i < 16; i++) w[i] = 0xA0 + i;
  HAL_Init();
  __HAL_RCC_GPIOA_CLK_ENABLE(); __HAL_RCC_GPIOB_CLK_ENABLE(); __HAL_RCC_AFIO_CLK_ENABLE(); __HAL_RCC_USART1_CLK_ENABLE(); __HAL_RCC_I2C1_CLK_ENABLE(); __HAL_RCC_DMA1_CLK_ENABLE();
  GPIO_InitTypeDef g = {GPIO_PIN_9, GPIO_MODE_AF_PP, GPIO_NOPULL, GPIO_SPEED_FREQ_HIGH}; HAL_GPIO_Init(GPIOA, &g);
  g.Pin = GPIO_PIN_6 | GPIO_PIN_7; g.Mode = GPIO_MODE_AF_OD; HAL_GPIO_Init(GPIOB, &g);
  USART1->BRR = 16; USART1->CR1 = USART_CR1_UE | USART_CR1_TE;
  i2c.Instance = I2C1; i2c.Init.ClockSpeed = SPEED; i2c.Init.DutyCycle = I2C_DUTYCYCLE_2; i2c.Init.AddressingMode = I2C_ADDRESSINGMODE_7BIT;
  i2c.Init.DualAddressMode = I2C_DUALADDRESS_DISABLE; i2c.Init.GeneralCallMode = I2C_GENERALCALL_DISABLE; i2c.Init.NoStretchMode = I2C_NOSTRETCH_DISABLE;
  bytes("init", HAL_I2C_Init(&i2c), b, 0);
  bytes("ready 48", HAL_I2C_IsDeviceReady(&i2c, 0x48 << 1, 2, 5), b, 0);
  bytes("ready 49", HAL_I2C_IsDeviceReady(&i2c, 0x49 << 1, 2, 5), b, 0);
  for (int n = 1; n < 6; n++) { int r = HAL_I2C_Mem_Read(&i2c, 0x48 << 1, 2, I2C_MEMADD_SIZE_8BIT, b, n, 10); bytes("polled", r, b, n); }
  int r = HAL_I2C_Mem_Write(&i2c, 0x50 << 1, 0x0104, I2C_MEMADD_SIZE_16BIT, w, 6, 10); bytes("eeprom write", r, w, 6);
  r = HAL_I2C_Mem_Read(&i2c, 0x50 << 1, 0x0103, I2C_MEMADD_SIZE_16BIT, b, 8, 10); bytes("eeprom read", r, b, 8);
  HAL_NVIC_EnableIRQ(I2C1_EV_IRQn); HAL_NVIC_EnableIRQ(I2C1_ER_IRQn); HAL_NVIC_EnableIRQ(DMA1_Channel6_IRQn); HAL_NVIC_EnableIRQ(DMA1_Channel7_IRQn);
  for (int n = 1; n < 6; n++) { HAL_I2C_Mem_Read_IT(&i2c, 0x48 << 1, 4, I2C_MEMADD_SIZE_8BIT, b, n); int r = waited(); bytes("interrupt", r, b, n); }
  HAL_I2C_Mem_Write_IT(&i2c, 0x48 << 1, 8, I2C_MEMADD_SIZE_8BIT, w + 8, 3); r = waited(); bytes("interrupt write", r, w + 8, 3);
  HAL_I2C_Master_Transmit_IT(&i2c, 0x33 << 1, w, 2); r = waited(); bytes("nobody", r, b, 0);
  dma(&tx, DMA1_Channel6, DMA_MEMORY_TO_PERIPH); dma(&rx, DMA1_Channel7, DMA_PERIPH_TO_MEMORY); __HAL_LINKDMA(&i2c, hdmatx, tx); __HAL_LINKDMA(&i2c, hdmarx, rx);
  for (int n = 1; n < 6; n++) { HAL_I2C_Mem_Read_DMA(&i2c, 0x48 << 1, 7, I2C_MEMADD_SIZE_8BIT, b, n); int r = waited(); bytes("dma", r, b, n); while (HAL_I2C_GetState(&i2c) != HAL_I2C_STATE_READY) ; }
  HAL_I2C_Mem_Write_DMA(&i2c, 0x50 << 1, 0x0200, I2C_MEMADD_SIZE_16BIT, w, 9); r = waited(); bytes("dma write", r, w, 9);
  r = HAL_I2C_Mem_Read(&i2c, 0x50 << 1, 0x0200, I2C_MEMADD_SIZE_16BIT, b, 10, 10); bytes("eeprom read", r, b, 10);
  w[0] = 0; HAL_I2C_Master_Transmit(&i2c, 0x48 << 1, w, 1, 10); r = HAL_I2C_Master_Receive(&i2c, 0x48 << 1, b, 12, 10); bytes("receive", r, b, 12);
  while (!(USART1->SR & USART_SR_TC)) ;
  return 0;
}
