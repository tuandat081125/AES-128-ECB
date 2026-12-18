#ifndef AES128_H
#define AES128_H

#include "xil_io.h"
#include "xil_types.h"

#ifdef __cplusplus
extern "C" {
#endif

/* Register offsets */
#define AES_CTRL      0x00
#define AES_STATUS    0x04
#define AES_KEY       0x10
#define AES_DIN       0x20
#define AES_DOUT      0x30

/* CTRL bits */
#define CTRL_START    (1u << 0)
#define CTRL_INV      (1u << 1)   /* 0 = mã hóa, 1 = giải mã */
#define CTRL_IRQ_EN   (1u << 2)
#define CTRL_IRQ_RST  (1u << 3)

/* STATUS bits */
#define STATUS_DONE   (1u << 0)
#define STATUS_BUSY   (1u << 1)

/* CTRL register access */
u32  AES_ReadCTRL(UINTPTR base);
void AES_SetCTRL(UINTPTR base, u32 mask);   /* đọc-sửa-ghi: CTRL |= mask */
void AES_WriteCTRL(UINTPTR base, u32 ctrl); /* ghi đè toàn bộ CTRL */

/* Data / key access (4 từ 32-bit = 128 bit) */
void AES_LoadKey(UINTPTR base, const u32 key[4]);
void AES_LoadDIN(UINTPTR base, const u32 din[4]);
void AES_ReadDOUT(UINTPTR base, u32 dout[4]);

/* STATUS register access */
u32  AES_ReadSTATUS(UINTPTR base);

#ifdef __cplusplus
}
#endif

#endif /* AES128_H */