/* main.c - sistem bilgi aracinin giris noktasi
   Kullanim: ./bilgi <komut> [secenek] */
#include <stdio.h>
#include <string.h>
#include "bilgi.h"

#define VARSAYILAN_DISK_YOLU "/"

/* Kullanim bilgisini verilen cikisa yazar.
   Yardim istendiginde stdout'a, hatali kullanimda stderr'e yazilir. */
static void kullanim_yazdir(const char *program, FILE *cikis)
{
    fprintf(cikis,
            "Kullanim: %s <komut> [secenek]\n"
            "\n"
            "Komutlar:\n"
            "  bellek        Bellek ve swap kullanimi\n"
            "  cpu           Islemci modeli, cekirdek, yuk, calisma suresi\n"
            "  disk [yol]    Disk ve inode dolulugu (varsayilan: %s)\n"
            "  surec         Calisan sureclerin listesi\n"
            "  hepsi         Yukaridakilerin tamami\n"
            "  yardim        Bu mesaji gosterir\n"
            "\n"
            "Cikti bicimi : her satir ANAHTAR:deger\n"
            "Cikis kodlari: 0 basarili, 1 bilgi okunamadi, 2 hatali kullanim\n",
            program, VARSAYILAN_DISK_YOLU);
}

int main(int argc, char *argv[])
{
    /* Hic komut verilmediyse */
    if (argc < 2) {
        fprintf(stderr, "HATA: komut belirtilmedi\n\n");
        kullanim_yazdir(argv[0], stderr);
        return 2;
    }

    const char *komut = argv[1];

    /* Yardim */
    if (strcmp(komut, "yardim") == 0 ||
        strcmp(komut, "-h") == 0 ||
        strcmp(komut, "--help") == 0) {
        kullanim_yazdir(argv[0], stdout);
        return 0;
    }

    /* disk: istege bagli bir yol parametresi alabilir */
    if (strcmp(komut, "disk") == 0) {
        if (argc > 3) {
            fprintf(stderr, "HATA: 'disk' komutu en fazla bir yol alir\n");
            return 2;
        }
        const char *yol = (argc == 3) ? argv[2] : VARSAYILAN_DISK_YOLU;
        return disk_bilgisi_yazdir(yol);
    }

    /* Diger komutlar ek parametre almaz */
    if (argc > 2) {
        fprintf(stderr, "HATA: '%s' komutu ek parametre almaz\n", komut);
        return 2;
    }

    if (strcmp(komut, "bellek") == 0)
        return bellek_bilgisi_yazdir();

    if (strcmp(komut, "cpu") == 0)
        return cpu_bilgisi_yazdir();

    if (strcmp(komut, "surec") == 0)
        return surec_listesi_yazdir();

    if (strcmp(komut, "hepsi") == 0) {
        int hata = 0;
        if (bellek_bilgisi_yazdir() != 0)                hata = 1;
        if (cpu_bilgisi_yazdir() != 0)                   hata = 1;
        if (disk_bilgisi_yazdir(VARSAYILAN_DISK_YOLU) != 0) hata = 1;
        if (surec_listesi_yazdir() != 0)                 hata = 1;
        return hata;
    }

    /* Buraya geldiysek komut taninmadi */
    fprintf(stderr, "HATA: bilinmeyen komut '%s'\n\n", komut);
    kullanim_yazdir(argv[0], stderr);
    return 2;
}