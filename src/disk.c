/* disk.c - statvfs() ile disk ve inode dolulugu */
#include <stdio.h>
#include <string.h>
#include <errno.h>
#include <sys/statvfs.h>
#include "bilgi.h"

int disk_bilgisi_yazdir(const char *yol)
{
    struct statvfs bilgi;

    /* statvfs: verilen yolun bulundugu dosya sisteminin bilgisini doldurur */
    if (statvfs(yol, &bilgi) != 0) {
        fprintf(stderr, "HATA: '%s' icin disk bilgisi alinamadi: %s\n",
                yol, strerror(errno));
        return 1;
    }

    /* Blok sayilarini KB'ye cevir (blok sayisi * blok boyutu / 1024) */
    unsigned long long blok_boyutu = bilgi.f_frsize;
    unsigned long long toplam   = (unsigned long long)bilgi.f_blocks * blok_boyutu / 1024;
    unsigned long long bos_tum  = (unsigned long long)bilgi.f_bfree  * blok_boyutu / 1024;
    unsigned long long bos      = (unsigned long long)bilgi.f_bavail * blok_boyutu / 1024;
    unsigned long long kullanilan = toplam - bos_tum;

    /* df ile ayni hesap: kullanilan / (kullanilan + kullanicinin bos alani),
       yukari yuvarlanir */
    unsigned long long payda = kullanilan + bos;
    unsigned long long yuzde = 0;
    if (payda > 0)
        yuzde = (kullanilan * 100 + payda - 1) / payda;

    /* Inode bilgisi (bazi dosya sistemleri inode bildirmez, 0 gelir) */
    unsigned long long inode_toplam = bilgi.f_files;
    unsigned long long inode_bos    = bilgi.f_ffree;
    unsigned long long inode_kullanilan = inode_toplam - inode_bos;
    unsigned long long inode_yuzde = 0;
    if (inode_toplam > 0)
        inode_yuzde = (inode_kullanilan * 100 + inode_toplam - 1) / inode_toplam;

    printf("DISK_YOL:%s\n", yol);
    printf("DISK_TOPLAM_KB:%llu\n", toplam);
    printf("DISK_KULLANILAN_KB:%llu\n", kullanilan);
    printf("DISK_BOS_KB:%llu\n", bos);
    printf("DISK_KULLANIM_YUZDE:%llu\n", yuzde);
    printf("INODE_TOPLAM:%llu\n", inode_toplam);
    printf("INODE_KULLANILAN:%llu\n", inode_kullanilan);
    printf("INODE_KULLANIM_YUZDE:%llu\n", inode_yuzde);

    return 0;
}