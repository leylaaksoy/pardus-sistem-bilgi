/* main.c - sistem bilgi aracinin giris noktasi */
#include "bilgi.h"

int main(void)
{
    int hata = 0;

    /* Gecici: simdilik tum bilgileri sirayla yazdiriyoruz.
       Adim 7'de alt komutlarla (./bilgi bellek, ./bilgi cpu) secilebilir olacak. */
    if (bellek_bilgisi_yazdir() != 0) hata = 1;
    if (cpu_bilgisi_yazdir() != 0)    hata = 1;
    if (disk_bilgisi_yazdir("/") != 0) hata = 1;
    if (surec_listesi_yazdir() != 0) hata = 1;

    return hata;
}