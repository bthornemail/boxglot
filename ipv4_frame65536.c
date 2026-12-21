#include <stdio.h>
#include <stdint.h>

/* First 20 primes (indices 0..19, covering 2..71) */
static const uint8_t PRIMES_20[20] = {
    2, 3, 5, 7, 11, 13, 17, 19, 23, 29,
    31, 37, 41, 43, 47, 53, 59, 61, 67, 71
};

/* Single-character nibble digital root (1..9, 0 for 0) */
static inline uint8_t digital_root(uint32_t n) {
    if (n == 0) return 0;
    return (uint8_t)(1U + ((n - 1U) % 9U));
}

/* Pack: [8B mode 0x80|0x81] [5B prime_idx << 3 | 3B octal_root] [8B cx] [8B cy] */
static inline uint32_t pack_ipv4_chiral(uint8_t is_proj, uint8_t p_idx, uint8_t cx, uint8_t cy) {
    uint8_t a = is_proj ? 0x81U : 0x80U;              /* 128 vs 129 */
    uint8_t p = PRIMES_20[p_idx % 20U];
    uint8_t droot = digital_root(p) & 0x07U;          /* 3-bit octal refraction */
    uint8_t b = (uint8_t)(((p_idx % 20U) << 3) | droot);
    return ((uint32_t)a << 24) | ((uint32_t)b << 16) | ((uint32_t)cx << 8) | (uint32_t)cy;
}

int main(void) {
    /* Example: Prime index 12 (P = 41, digital root = 5), canonical (89, 23), frame 60 */
    uint16_t frame16 = 60U; /* 0..65535 (2^16) */
    uint32_t ip_aff  = pack_ipv4_chiral(0, 12, 89, 23);
    uint32_t ip_proj = ip_aff ^ (1U << 24); /* Single-bit CAS carry: 128.x.y.z -> 129.x.y.z */

    printf("Affine IPv4     : %u.%u.%u.%u (0x%08X) | Frame16=%u\n",
           (ip_aff >> 24) & 0xFF, (ip_aff >> 16) & 0xFF,
           (ip_aff >> 8) & 0xFF, ip_aff & 0xFF, ip_aff, frame16);

    printf("Projective IPv4 : %u.%u.%u.%u (0x%08X) | Frame16=%u\n",
           (ip_proj >> 24) & 0xFF, (ip_proj >> 16) & 0xFF,
           (ip_proj >> 8) & 0xFF, ip_proj & 0xFF, ip_proj, frame16);

    printf("48-bit MAC Dual : %02x:%02x:%02x:%02x:%02x:%02x\n",
           (ip_proj >> 24) & 0xFF, (ip_proj >> 16) & 0xFF,
           (ip_proj >> 8) & 0xFF, ip_proj & 0xFF,
           (frame16 >> 8) & 0xFF, frame16 & 0xFF);
    return 0;
}
