#include "aes128.h"


u32 AES_ReadCTRL(UINTPTR base)
{
    return Xil_In32(base + AES_CTRL);
}

void AES_SetCTRL(UINTPTR base, u32 mask)
{
    Xil_Out32(base + AES_CTRL, Xil_In32(base + AES_CTRL) | mask);
}

void AES_WriteCTRL(UINTPTR base, u32 ctrl)
{
    Xil_Out32(base + AES_CTRL, ctrl);
}

void AES_LoadKey(UINTPTR base, const u32 key[4])
{
    for (int i = 0; i < 4; i++)
        Xil_Out32(base + AES_KEY + 4*i, key[i]);
}

void AES_LoadDIN(UINTPTR base, const u32 din[4])
{
    for (int i = 0; i < 4; i++)
        Xil_Out32(base + AES_DIN + 4*i, din[i]);
}

void AES_ReadDOUT(UINTPTR base, u32 dout[4])
{
    for (int i = 0; i < 4; i++)
        dout[i] = Xil_In32(base + AES_DOUT + 4*i);
}

u32 AES_ReadSTATUS(UINTPTR base)
{
    return Xil_In32(base + AES_STATUS);
}