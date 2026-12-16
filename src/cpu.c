/* cpu.c - islemci, sistem yuku ve calisma suresi bilgisi */
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include "bilgi.h"

/* /proc/stat dosyasinin ilk satirindan (cpu ...) toplam ve bosta
   gecen sureyi okur. Basarida 0, hatada -1 dondurur.
   static: bu fonksiyon sadece bu dosyanin icinde kullanilir. */
static int cpu_sureleri_oku(unsigned long long *toplam, unsigned long long *bosta)
{
    FILE *dosya = fopen("/proc/stat", "r");
    if (dosya == NULL)
        return -1;

    unsigned long long user, nice, system, idle, iowait, irq, softirq, steal;
    int okunan = fscanf(dosya, "cpu %llu %llu %llu %llu %llu %llu %llu %llu",
                        &user, &nice, &system, &idle,
                        &iowait, &irq, &softirq, &steal);
    fclose(dosya);

    if (okunan != 8)
        return -1;

    *bosta  = idle + iowait;
    *toplam = user + nice + system + idle + iowait + irq + softirq + steal;
    return 0;
}

int cpu_bilgisi_yazdir(void)
{
    FILE *dosya;
    char satir[512];

    /* --- 1) Islemci modeli ve cekirdek sayisi: /proc/cpuinfo --- */
    dosya = fopen("/proc/cpuinfo", "r");
    if (dosya == NULL) {
        perror("HATA: /proc/cpuinfo acilamadi");
        return 1;
    }

    char model[256] = "bilinmiyor";
    int model_bulundu = 0;
    int cekirdek = 0;

    while (fgets(satir, sizeof satir, dosya) != NULL) {
        if (strncmp(satir, "processor", 9) == 0) {
            cekirdek++;
        } else if (!model_bulundu && strncmp(satir, "model name", 10) == 0) {
            /* "model name\t: Intel(R) Core..." -> iki noktadan sonrasini al */
            char *iki_nokta = strchr(satir, ':');
            if (iki_nokta != NULL) {
                snprintf(model, sizeof model, "%s", iki_nokta + 2);
                model[strcspn(model, "\n")] = '\0';   /* satir sonunu sil */
                model_bulundu = 1;
            }
        }
    }
    fclose(dosya);

    /* --- 2) Sistem yuku: /proc/loadavg --- */
    double yuk1, yuk5, yuk15;
    dosya = fopen("/proc/loadavg", "r");
    if (dosya == NULL) {
        perror("HATA: /proc/loadavg acilamadi");
        return 1;
    }
    if (fscanf(dosya, "%lf %lf %lf", &yuk1, &yuk5, &yuk15) != 3) {
        fprintf(stderr, "HATA: /proc/loadavg okunamadi\n");
        fclose(dosya);
        return 1;
    }
    fclose(dosya);

    /* --- 3) Calisma suresi: /proc/uptime --- */
    double saniye_ondalik;
    dosya = fopen("/proc/uptime", "r");
    if (dosya == NULL) {
        perror("HATA: /proc/uptime acilamadi");
        return 1;
    }
    if (fscanf(dosya, "%lf", &saniye_ondalik) != 1) {
        fprintf(stderr, "HATA: /proc/uptime okunamadi\n");
        fclose(dosya);
        return 1;
    }
    fclose(dosya);

    long saniye = (long)saniye_ondalik;
    long gun    = saniye / 86400;
    long saat   = (saniye % 86400) / 3600;
    long dakika = (saniye % 3600) / 60;

    /* --- 4) Anlik CPU kullanimi: /proc/stat iki kez okunur --- */
    unsigned long long toplam1, bosta1, toplam2, bosta2;
    if (cpu_sureleri_oku(&toplam1, &bosta1) != 0) {
        fprintf(stderr, "HATA: /proc/stat okunamadi\n");
        return 1;
    }
    usleep(500000);   /* yarim saniye bekle */
    if (cpu_sureleri_oku(&toplam2, &bosta2) != 0) {
        fprintf(stderr, "HATA: /proc/stat okunamadi\n");
        return 1;
    }

    unsigned long long toplam_fark = toplam2 - toplam1;
    unsigned long long bosta_fark  = bosta2 - bosta1;
    unsigned long long kullanim = 0;
    if (toplam_fark > 0)
        kullanim = (toplam_fark - bosta_fark) * 100 / toplam_fark;

    /* --- Cikti: ANAHTAR:deger --- */
    printf("CPU_MODEL:%s\n", model);
    printf("CPU_CEKIRDEK:%d\n", cekirdek);
    printf("CPU_KULLANIM_YUZDE:%llu\n", kullanim);
    printf("YUK_1DK:%.2f\n", yuk1);
    printf("YUK_5DK:%.2f\n", yuk5);
    printf("YUK_15DK:%.2f\n", yuk15);
    printf("CALISMA_SURESI_SN:%ld\n", saniye);
    printf("CALISMA_SURESI:%ld gun %ld saat %ld dakika\n", gun, saat, dakika);

    return 0;
}