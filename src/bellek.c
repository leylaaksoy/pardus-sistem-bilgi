/* bellek.c - /proc/meminfo dosyasindan bellek bilgisi okur */
#include <stdio.h>
#include <string.h>
#include "bilgi.h"

int bellek_bilgisi_yazdir(void)
{
    FILE *dosya = fopen("/proc/meminfo", "r");
    if (dosya == NULL) {
        perror("HATA: /proc/meminfo acilamadi");
        return 1;
    }

    char satir[256];
    char anahtar[64];
    unsigned long deger;
    unsigned long toplam = 0, kullanilabilir = 0, bos = 0;
    unsigned long swap_toplam = 0, swap_bos = 0;

    /* Dosyayi satir satir oku */
    while (fgets(satir, sizeof satir, dosya) != NULL) {
        /* "MemTotal:   4027384 kB" -> anahtar="MemTotal", deger=4027384 */
        if (sscanf(satir, "%63[^:]: %lu", anahtar, &deger) != 2)
            continue;

        if (strcmp(anahtar, "MemTotal") == 0)          toplam = deger;
        else if (strcmp(anahtar, "MemAvailable") == 0) kullanilabilir = deger;
        else if (strcmp(anahtar, "MemFree") == 0)      bos = deger;
        else if (strcmp(anahtar, "SwapTotal") == 0)    swap_toplam = deger;
        else if (strcmp(anahtar, "SwapFree") == 0)     swap_bos = deger;
    }
    fclose(dosya);

    if (toplam == 0) {
        fprintf(stderr, "HATA: MemTotal degeri okunamadi\n");
        return 1;
    }

    unsigned long kullanilan = toplam - kullanilabilir;

    printf("BELLEK_TOPLAM_KB:%lu\n", toplam);
    printf("BELLEK_KULLANILAN_KB:%lu\n", kullanilan);
    printf("BELLEK_KULLANILABILIR_KB:%lu\n", kullanilabilir);
    printf("BELLEK_BOS_KB:%lu\n", bos);
    printf("BELLEK_KULLANIM_YUZDE:%lu\n", kullanilan * 100 / toplam);
    printf("SWAP_TOPLAM_KB:%lu\n", swap_toplam);
    printf("SWAP_KULLANILAN_KB:%lu\n", swap_toplam - swap_bos);

    return 0;
}