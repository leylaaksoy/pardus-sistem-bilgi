#!/bin/bash
# arac.sh - Pardus Sistem Bilgi Araci: giris noktasi
# Kip ve yapilacak islem komut satiri parametresiyle secilir.

# Betigin bulundugu dizin (hangi dizinden calistirilirsa calistirilsin)
PROJE_DIZINI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Ortak fonksiyonlari yukle
if [ ! -f "$PROJE_DIZINI/lib/islevler.sh" ]; then
    echo "HATA: $PROJE_DIZINI/lib/islevler.sh bulunamadı" >&2
    exit 1
fi
# shellcheck source=lib/islevler.sh
source "$PROJE_DIZINI/lib/islevler.sh"

kullanim_goster() {
    local ad
    ad=$(basename "$0")
    cat << EOF
Pardus Sistem Bilgi Aracı

Kullanım: $ad <seçenek> [parametre]

Arayüzler:
  --tui                  Terminal arayüzü (whiptail)
  --gui                  Grafik arayüz (Zenity)
Bilgi (CLI kipi, pencere açmaz):
  --bellek               Bellek ve swap kullanımı
  --cpu                  İşlemci modeli, kullanım, yük, açık kalma süresi
  --disk [yol]           Disk ve inode doluluğu (varsayılan: /)
  --surec [bellek|cpu]   En çok kaynak kullanan süreçler (varsayılan: bellek)
  --rapor                Tüm bilgileri raporlar/ dizinine tarihli dosya olarak kaydeder

Diğer:
  --cron-ekle ["zaman"]  Rapor işlevini cron'a ekler (varsayılan: arac.conf'taki CRON_ZAMANI)
  --cron-kaldir          Cron görevini kaldırır
  --cron-durum           Cron görevinin ekli olup olmadığını gösterir
  --kontrol              Ayarları ve bağımlılıkları gösterir
  --yardim, -h           Bu mesajı gösterir

Ayarlar arac.conf dosyasından okunur, ortam değişkeniyle ezilebilir:
  BELLEK_ESIK=50 $ad --bellek
EOF
}

# Parametre yoksa veya yardim istendiyse hazirlik yapmadan kullanimi goster
if [ "$#" -eq 0 ]; then
    kullanim_goster >&2
    exit 2
fi
case "$1" in
    --yardim|-h|--help)
        kullanim_goster
        exit 0
        ;;
esac

# Ayarlar, dizinler, bagimliliklar ve C programi hazir mi?
baslangic_hazirligi "$@" || exit 1

secenek="$1"
shift   # secenegi listeden cikar; varsa parametresi artik $1 oldu

case "$secenek" in
    --gui)
        if [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ]; then
            hata_ver "GUI kipi için grafik oturum gerekli (DISPLAY tanımlı değil)"
            exit 1
        fi
        bagimlilik_kontrol zenity || exit 1
        # shellcheck source=lib/gui.sh
        source "$PROJE_DIZINI/lib/gui.sh"
        gui_baslat
        ;;
    --tui)
        if [ ! -t 0 ] || [ ! -t 1 ]; then
            hata_ver "TUI kipi bir terminal içinde çalıştırılmalıdır"
            exit 1
        fi
        bagimlilik_kontrol whiptail || exit 1
        # shellcheck source=lib/tui.sh
        source "$PROJE_DIZINI/lib/tui.sh"
        tui_baslat
        ;;
    --bellek)
        bellek_ozeti
        ;;
    --cpu)
        cpu_ozeti
        ;;
    --disk)
        disk_ozeti "${1:-/}"
        ;;
    --surec)
        surec_ozeti "${1:-bellek}"
        ;;
    --rapor)
        rapor_olustur_ve_goster
        ;;
    --cron-ekle)
        cron_ekle "$1"
        ;;
    --cron-kaldir)
        cron_kaldir
        ;;
    --cron-durum)
        cron_durumu
        ;;
    --kontrol)
        echo "Ayar dosyası : ${ARAC_AYAR_DOSYASI:-$PROJE_DIZINI/arac.conf}"
        echo "Rapor dizini : $RAPOR_DIZINI"
        echo "Log dosyası  : $LOG_DOSYASI"
        echo "Eşikler      : bellek %$BELLEK_ESIK, cpu %$CPU_ESIK, disk %$DISK_ESIK"
        echo "Süreç sayısı : $SUREC_SAYISI"
        echo "C programı   : $BILGI_PROGRAMI"
        echo "Her şey hazır."
        ;;
    *)
        hata_ver "Bilinmeyen seçenek: $secenek"
        kullanim_goster >&2
        exit 2
        ;;
esac

# case icinde son calisan komutun cikis kodunu sakla ve loga yaz
cikis_kodu=$?
log_yaz "BILGI" "İşlem bitti: $secenek (çıkış kodu: $cikis_kodu)"
exit "$cikis_kodu"