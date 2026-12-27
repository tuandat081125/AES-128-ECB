#ifndef AES128_H
#define AES128_H

#include "xil_types.h"
#include "xparameters.h"

/* Neu bao loi o day: mo xparameters.h, tim macro BASEADDR cua AES IP */
#define AES128_BASEADDR     XPAR_AES128_IP_0_BASEADDR

/* Offset thanh ghi */
#define AES128_CTRL         0x00
#define AES128_STATUS       0x04
#define AES128_KEY          0x10
#define AES128_DATA_IN      0x20
#define AES128_DATA_OUT     0x30

#define AES128_CTRL_START   0x1
#define AES128_CTRL_INV     0x2
#define AES128_STATUS_DONE  0x1
#define AES128_STATUS_BUSY  0x2

/* Ham tra ve 0 neu thanh cong, -1 neu qua thoi gian cho */
void aes128_set_key(const u8 key[16]);
int  aes128_encrypt(const u8 in[16], u8 out[16]);
int  aes128_decrypt(const u8 in[16], u8 out[16]);

#endif
