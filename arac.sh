#!/bin/bash
# arac.sh - Pardus Sistem Bilgi Araci: giris noktasi
# Kullanim: ./arac.sh <secenek>

# Betigin bulundugu dizin (hangi dizinden calistirilirsa calistirilsin)
PROJE_DIZINI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Ortak fonksiyonlari yukle
if [ ! -f "$PROJE_DIZINI/lib/islevler.sh" ]; then
    echo "HATA: $PROJE_DIZINI/lib/islevler.sh bulunamadı" >&2
    exit 1
fi
# shellcheck source=lib/islevler.sh
source "$PROJE_DIZINI/lib/islevler.sh"

# Ayarlar, dizinler, bagimliliklar ve C programi hazir mi?
baslangic_hazirligi "$@" || exit 1

case "$1" in
    --rapor)
        rapor_dosyasi=$(rapor_olustur) || exit 1
        cat "$rapor_dosyasi"
        echo
        echo "Rapor kaydedildi: $rapor_dosyasi"
        ;;
    --kontrol)
        echo "Ayar dosyası   : ${ARAC_AYAR_DOSYASI:-$PROJE_DIZINI/arac.conf}"
        echo "Rapor dizini   : $RAPOR_DIZINI"
        echo "Log dosyası    : $LOG_DOSYASI"
        echo "Eşikler        : bellek %$BELLEK_ESIK, cpu %$CPU_ESIK, disk %$DISK_ESIK"
        echo "Süreç sayısı   : $SUREC_SAYISI"
        echo "C programı     : $BILGI_PROGRAMI"
        echo "Her şey hazır."
        ;;
    *)
        echo "Kullanım: $0 --kontrol | --rapor" >&2
        exit 2
        ;;
esac