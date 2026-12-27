#include "aes128.h"
#include "xil_io.h"

#define AES128_TIMEOUT  100000

/* Ghi 16 byte vao 4 thanh ghi, byte 0 nam o bit [127:120] */
static void write128(u32 offset, const u8 data[16])
{
    int i;
    for (i = 0; i < 4; i++) {
        u32 word = ((u32)data[4 * i]     << 24) |
                   ((u32)data[4 * i + 1] << 16) |
                   ((u32)data[4 * i + 2] <<  8) |
                   ((u32)data[4 * i + 3]);
        Xil_Out32(AES128_BASEADDR + offset + 4 * i, word);
    }
}

static void read128(u32 offset, u8 data[16])
{
    int i;
    for (i = 0; i < 4; i++) {
        u32 word = Xil_In32(AES128_BASEADDR + offset + 4 * i);
        data[4 * i]     = (u8)(word >> 24);
        data[4 * i + 1] = (u8)(word >> 16);
        data[4 * i + 2] = (u8)(word >> 8);
        data[4 * i + 3] = (u8)word;
    }
}

static int run(const u8 in[16], u8 out[16], u32 ctrl)
{
    int t;

    write128(AES128_DATA_IN, in);
    Xil_Out32(AES128_BASEADDR + AES128_CTRL, ctrl);

    for (t = 0; t < AES128_TIMEOUT; t++) {
        if (Xil_In32(AES128_BASEADDR + AES128_STATUS) & AES128_STATUS_DONE) {
            read128(AES128_DATA_OUT, out);
            return 0;
        }
    }
    return -1;
}

void aes128_set_key(const u8 key[16])
{
    write128(AES128_KEY, key);
}

int aes128_encrypt(const u8 in[16], u8 out[16])
{
    return run(in, out, AES128_CTRL_START);
}

int aes128_decrypt(const u8 in[16], u8 out[16])
{
    return run(in, out, AES128_CTRL_START | AES128_CTRL_INV);
}