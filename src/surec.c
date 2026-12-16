/* surec.c - /proc altindaki surec dizinlerini tarayarak surec listesi */
#include <stdio.h>
#include <string.h>
#include <ctype.h>
#include <dirent.h>
#include <unistd.h>
#include <pwd.h>
#include <sys/stat.h>
#include "bilgi.h"

/* Bir dizin adinin sadece rakamlardan olusup olusmadigini kontrol eder.
   /proc altinda sadece rakam olan dizinler surectir (PID). */
static int sadece_rakam_mi(const char *ad)
{
    if (*ad == '\0')
        return 0;
    for (; *ad != '\0'; ad++)
        if (!isdigit((unsigned char)*ad))
            return 0;
    return 1;
}

int surec_listesi_yazdir(void)
{
    DIR *proc = opendir("/proc");
    if (proc == NULL) {
        perror("HATA: /proc dizini acilamadi");
        return 1;
    }

    long sayfa_kb  = sysconf(_SC_PAGESIZE) / 1024;  /* bir bellek sayfasi kac KB */
    long saat_tiki = sysconf(_SC_CLK_TCK);          /* saniyede kac "tick" */
    int sayac = 0;
    struct dirent *girdi;

    while ((girdi = readdir(proc)) != NULL) {
        if (!sadece_rakam_mi(girdi->d_name))
            continue;

        /* --- /proc/PID/stat dosyasini oku --- */
        char yol[300];
        snprintf(yol, sizeof yol, "/proc/%s/stat", girdi->d_name);
        FILE *dosya = fopen(yol, "r");
        if (dosya == NULL)
            continue;   /* surec bu arada sonlanmis olabilir, atla */

        char satir[1024];
        if (fgets(satir, sizeof satir, dosya) == NULL) {
            fclose(dosya);
            continue;
        }
        fclose(dosya);

        /* --- Sureç adi: ilk '(' ile son ')' arasi --- */
        char *ac   = strchr(satir, '(');
        char *kapa = strrchr(satir, ')');
        if (ac == NULL || kapa == NULL || kapa < ac)
            continue;

        char ad[256];
        size_t uzunluk = (size_t)(kapa - ac - 1);
        if (uzunluk >= sizeof ad)
            uzunluk = sizeof ad - 1;
        memcpy(ad, ac + 1, uzunluk);
        ad[uzunluk] = '\0';

        /* --- ')' sonrasindaki alanlar ---
           3: durum, 4-13: atla, 14: utime, 15: stime,
           16-23: atla, 24: rss
           %*d ve %*u: oku ama hicbir yere kaydetme */
        char durum;
        unsigned long utime, stime;
        long rss;
        if (sscanf(kapa + 2,
                   "%c %*d %*d %*d %*d %*d %*u %*u %*u %*u %*u %lu %lu "
                   "%*d %*d %*d %*d %*d %*d %*s %*s %ld",
                   &durum, &utime, &stime, &rss) != 4)
            continue;

        /* --- Surecin sahibi: /proc/PID dizininin sahibi --- */
        char kullanici[64] = "?";
        struct stat dizin_bilgisi;
        snprintf(yol, sizeof yol, "/proc/%s", girdi->d_name);
        if (stat(yol, &dizin_bilgisi) == 0) {
            struct passwd *pw = getpwuid(dizin_bilgisi.st_uid);
            if (pw != NULL)
                snprintf(kullanici, sizeof kullanici, "%s", pw->pw_name);
            else
                snprintf(kullanici, sizeof kullanici, "%u",
                         (unsigned)dizin_bilgisi.st_uid);
        }

        long bellek_kb = rss * sayfa_kb;
        unsigned long cpu_ms = (utime + stime) * 1000 / saat_tiki;

        /* Ad en sona: icinde ':' olsa bile diger alanlar bozulmaz */
        printf("SUREC:%s:%s:%c:%ld:%lu:%s\n",
               girdi->d_name, kullanici, durum, bellek_kb, cpu_ms, ad);
        sayac++;
    }

    closedir(proc);
    printf("SUREC_SAYISI:%d\n", sayac);
    return 0;
}