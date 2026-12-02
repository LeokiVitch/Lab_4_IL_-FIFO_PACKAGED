#include <stdio.h>
#include <stdint.h>
#include "platform.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "xil_io.h"
#include "xil_cache.h"
#include "sleep.h"

#define MULT_BASE_ADDR  (0x43C00000U)
#define A_REG_ADDR      (MULT_BASE_ADDR + 0x00U)
#define B_REG_ADDR      (MULT_BASE_ADDR + 0x04U)
#define P_REG_ADDR      (MULT_BASE_ADDR + 0x08U)

#define BRAM_BASE_ADDR  (0x40000000U)
#define NUM_PRODUCTS    32U

int main()
{
    init_platform();

    // Keep memory accesses uncached for this standalone BRAM test.
    Xil_DCacheDisable();

    xil_printf("\r\nIsaac E. Lewis\r\n");
    xil_printf("Start of Multiplier and BRAM Test\r\n\r\n");

    // First loop: calculate with the multiplier IP and store in BRAM.
    for (uint32_t i = 1U; i <= NUM_PRODUCTS; i++)
    {
        Xil_Out32(A_REG_ADDR, i);
        Xil_Out32(B_REG_ADDR, i);

        // Allow the registered multiplier output to settle.
        usleep(1U);

        uint32_t a_val = Xil_In32(A_REG_ADDR);
        uint32_t b_val = Xil_In32(B_REG_ADDR);
        uint32_t p_val = Xil_In32(P_REG_ADDR);

        // Each 32-bit BRAM entry occupies four bytes.
        uint32_t bram_addr = BRAM_BASE_ADDR + ((i - 1U) * 4U);
        Xil_Out32(bram_addr, p_val);

        xil_printf("%d x %d = %d -> BRAM address 0x%08x\r\n",
                   (int)a_val, (int)b_val, (int)p_val,
                   (unsigned int)bram_addr);
    }

    xil_printf("\r\nBRAM Contents\r\n");

    uint32_t errors = 0U;

    // Second loop: read all products back after storing them.
    for (uint32_t k = 0U; k < NUM_PRODUCTS; k++)
    {
        uint32_t bram_addr = BRAM_BASE_ADDR + (k * 4U);
        uint32_t p_val = Xil_In32(bram_addr);
        uint32_t expected = (k + 1U) * (k + 1U);

        xil_printf("Entry %d | Address: 0x%08x | Data: %d\r\n",
                   (int)k, (unsigned int)bram_addr, (int)p_val);

        // The CPU calculates this value only to verify the result.
        if (p_val != expected)
        {
            errors++;
            xil_printf("ERROR: Expected %d\r\n", (int)expected);
        }
    }

    if (errors == 0U)
        xil_printf("\r\nPASS: All 32 BRAM entries are correct.\r\n");
    else
        xil_printf("\r\nFAIL: %d BRAM entries are incorrect.\r\n",
                   (int)errors);

    xil_printf("End of Multiplier and BRAM Test\r\n");

    cleanup_platform();
    return (errors == 0U) ? 0 : 1;
}