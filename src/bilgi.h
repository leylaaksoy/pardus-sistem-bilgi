/* bilgi.h - sistem bilgi fonksiyonlarinin bildirimleri */
#ifndef BILGI_H
#define BILGI_H

/* /proc/meminfo dosyasini okuyup bellek bilgisini yazdirir.
   Basarida 0, hatada 1 dondurur. */
int bellek_bilgisi_yazdir(void);


/* /proc/cpuinfo, /proc/loadavg, /proc/uptime ve /proc/stat dosyalarindan
   islemci bilgisini yazdirir. Basarida 0, hatada 1 dondurur. */
int cpu_bilgisi_yazdir(void);


/* statvfs() ile verilen yolun bulundugu diskin ve inode'larin
   dolulugunu yazdirir. Basarida 0, hatada 1 dondurur. */
int disk_bilgisi_yazdir(const char *yol);


/* /proc altindaki surec dizinlerini tarayip her surec icin
   SUREC:pid:kullanici:durum:bellek_kb:cpu_ms:ad satiri yazdirir.
   Basarida 0, hatada 1 dondurur. */
int surec_listesi_yazdir(void);

#endif
