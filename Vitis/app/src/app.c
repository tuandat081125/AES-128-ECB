#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xintc.h"
#include "xuartlite.h"
#include "xparameters.h"
#include "aes128.h"


#define INTC_BASE     XPAR_XINTC_0_BASEADDR       // base intc
#define UART_BASE     XPAR_XUARTLITE_0_BASEADDR   // base uart
#define AES_BASE      0x44A00000                  // SỬA: xem Address Editor

#define UART_INTR_ID  0     // chân In0 trên Concat
#define AES_INTR_ID   1     // chân In1 trên Concat

#define RX_NOEMPTY    XUL_SR_RX_FIFO_VALID_DATA

XIntc         intc;
XUartLite     uart;
XUartLite_Config *uart_config;

volatile int aes_done = 0;
volatile int start_req = 0;

void uart_handler(void *CallbackRef)
{
    XUartLite *InstancePtr = (XUartLite*)CallbackRef;
    u8 c;

    // đọc hết RX FIFO, mỗi lần 1 byte
    while (XUartLite_Recv(InstancePtr, &c, 1) == 1) {
        if (c == 's')
            start_req = 1;
    }
}

void aes_handler(void *CallbackRef)
{
    (void)CallbackRef;
    AES_SetCTRL(AES_BASE, CTRL_IRQ_RST);
    aes_done = 1;
}

void uart_init()
{
    uart_config = XUartLite_LookupConfig(UART_BASE);
    int status = XUartLite_CfgInitialize(&uart, uart_config, uart_config->RegBaseAddr);
    if (status == XST_SUCCESS)
        xil_printf("UART INIT SUCCESSFUL\r\n");
    else
        xil_printf("UART INIT FAILED\r\n");

    while (XUartLite_IsSending(&uart));
    XUartLite_ResetFifos(&uart);
}

void intc_init()
{
    int status = XIntc_Initialize(&intc, INTC_BASE);
    if (status == XST_SUCCESS)
        xil_printf("INTC INIT SUCCESSFUL\r\n");
    else
        xil_printf("INTC INIT FAILED\r\n");

    status = XIntc_SelfTest(&intc);
    if (status == XST_SUCCESS)
        xil_printf("INTC SELF TEST SUCCESSFUL\r\n");
    else
        xil_printf("INTC SELF TEST FAILED\r\n");

    // Exception handler
    Xil_ExceptionInit();
    Xil_ExceptionRegisterHandler(XIL_EXCEPTION_ID_INT,
        (Xil_ExceptionHandler)XIntc_InterruptHandler, &intc);
    Xil_ExceptionEnable();

    // ID ngắt -> handler
    XIntc_Connect(&intc, UART_INTR_ID, (XInterruptHandler)uart_handler, &uart);
    XIntc_Connect(&intc, AES_INTR_ID,  (XInterruptHandler)aes_handler, NULL);

    // Bật ngắt ở phía UART
    XUartLite_EnableInterrupt(&uart);

    // Start intc, rồi enable từng ID
    XIntc_Start(&intc, XIN_REAL_MODE);
    XIntc_Enable(&intc, UART_INTR_ID);
    XIntc_Enable(&intc, AES_INTR_ID);
}

void aes_test(const u32 key[4], const u32 din[4], const u32 expect[4], int inv)
{
    u32 dout[4];
    int ok = 1;

    u32 aes_mode = inv ? CTRL_INV : 0;

    AES_LoadKey(AES_BASE, key);
    AES_LoadDIN(AES_BASE, din);

    aes_done = 0;
    AES_WriteCTRL(AES_BASE, aes_mode | CTRL_IRQ_EN | CTRL_START);
    while (!aes_done);

    AES_ReadDOUT(AES_BASE, dout);

    xil_printf("Cipher: %08x%08x%08x%08x\r\n", dout[0], dout[1], dout[2], dout[3]);
    for (int i = 0; i < 4; i++)
        if (dout[i] != expect[i]) ok = 0;
    xil_printf(ok ? "PASS\r\n" : "FAIL\r\n");
}

// FIPS-197 Appendix C.1
u32 test_key[4] = {0x00010203, 0x04050607, 0x08090a0b, 0x0c0d0e0f};
u32 test_pt[4]  = {0x00112233, 0x44556677, 0x8899aabb, 0xccddeeff};  // bản rõ
u32 test_ct[4]  = {0x69c4e0d8, 0x6a7b0430, 0xd8cdb780, 0x70b4c55a};  // bản mã

int main(void)
{
    uart_init();
    intc_init();

    while (1) {
        if (start_req) {                                  
            start_req = 0;
            aes_test(test_key, test_pt, test_ct, 0);      // Encrpyt
            aes_test(test_key, test_ct, test_pt, 1);      // Decrypt
        }
    }
    return 0;
}
