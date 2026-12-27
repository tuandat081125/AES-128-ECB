#include <string.h>
#include "xil_printf.h"
#include "xtmrctr.h"
#include "xparameters.h"
#include "aes128.h"

#define TIMER_BASEADDR  XPAR_XTMRCTR_0_BASEADDR

static XTmrCtr timer;

/* Vector kiem tra FIPS-197 */
static const u8 key[16] = {
    0x00, 0x01, 0x02, 0x03, 0x04, 0x05, 0x06, 0x07,
    0x08, 0x09, 0x0a, 0x0b, 0x0c, 0x0d, 0x0e, 0x0f
};
static const u8 plain[16] = {
    0x00, 0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77,
    0x88, 0x99, 0xaa, 0xbb, 0xcc, 0xdd, 0xee, 0xff
};
static const u8 cipher[16] = {
    0x69, 0xc4, 0xe0, 0xd8, 0x6a, 0x7b, 0x04, 0x30,
    0xd8, 0xcd, 0xb7, 0x80, 0x70, 0xb4, 0xc5, 0x5a
};

static void print_block(const char *name, const u8 data[16])
{
    int i;
    xil_printf("%s: ", name);
    for (i = 0; i < 16; i++) {
        xil_printf("%02x", data[i]);
    }
    xil_printf("\r\n");
}

static void test(const char *name, int (*func)(const u8 *, u8 *),
                 const u8 in[16], const u8 expected[16])
{
    u8 out[16];
    u32 cycles;
    int status;

    XTmrCtr_Reset(&timer, 0);
    XTmrCtr_Start(&timer, 0);
    status = func(in, out);
    XTmrCtr_Stop(&timer, 0);
    cycles = XTmrCtr_GetValue(&timer, 0);

    xil_printf("\r\n--- %s ---\r\n", name);
    if (status != 0) {
        xil_printf("TIMEOUT\r\n");
        return;
    }
    print_block("Input ", in);
    print_block("Output", out);
    xil_printf("Cycles: %d\r\n", (int)cycles);
    xil_printf("%s\r\n", memcmp(out, expected, 16) == 0 ? "PASS" : "FAIL");
}

int main(void)
{
    if (XTmrCtr_Initialize(&timer, TIMER_BASEADDR) != XST_SUCCESS) {
        xil_printf("Timer init failed\r\n");
        return -1;
    }

    xil_printf("\r\nAES-128 test\r\n");
    aes128_set_key(key);

    test("Encrypt", aes128_encrypt, plain, cipher);
    test("Decrypt", aes128_decrypt, cipher, plain);

    return 0;
}
