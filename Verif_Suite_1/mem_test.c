#include <stdint.h>

#define DMEM_BASE  ((volatile uint32_t *)0x00000200u)
#define DMEM_WORDS 512u

uint32_t run_mem_tests(void) {
    for (uint32_t bit = 0u; bit < 32u; bit++) {
        uint32_t pat = (1u << bit);
        DMEM_BASE[0] = pat;
        if (DMEM_BASE[0] != pat) return 1u;

        DMEM_BASE[0] = ~pat;
        if (DMEM_BASE[0] != ~pat) return 2u;
    }

    for (uint32_t i = 0u; i < DMEM_WORDS; i++) {
        DMEM_BASE[i] = 0x00000000u;
    }
    for (uint32_t i = 0u; i < DMEM_WORDS; i++) {
        if (DMEM_BASE[i] != 0x00000000u) return 3u;
        DMEM_BASE[i] = 0xFFFFFFFFu;
    }
    for (uint32_t i = 0u; i < DMEM_WORDS; i++) {
        if (DMEM_BASE[i] != 0xFFFFFFFFu) return 4u;
        DMEM_BASE[i] = 0x00000000u;
    }
    for (int32_t i = (int32_t)DMEM_WORDS - 1; i >= 0; i--) {
        if (DMEM_BASE[i] != 0x00000000u) return 5u;
        DMEM_BASE[i] = 0xFFFFFFFFu;
    }
    for (int32_t i = (int32_t)DMEM_WORDS - 1; i >= 0; i--) {
        if (DMEM_BASE[i] != 0xFFFFFFFFu) return 6u;
        DMEM_BASE[i] = 0x00000000u;
    }
    for (int32_t i = (int32_t)DMEM_WORDS - 1; i >= 0; i--) {
        if (DMEM_BASE[i] != 0x00000000u) return 7u;
    }

    return 0u;
}

int main(void) {
    uint32_t status = run_mem_tests();
    register uint32_t x11_out asm("x11") = (status == 0u) ? 0xCAFE0000u : (0xDEAD0000u | status);
    asm volatile("" : : "r"(x11_out));
    while (1) { }
    return 0;
}
