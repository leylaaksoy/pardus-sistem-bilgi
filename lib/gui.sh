#!/bin/bash
# lib/gui.sh - Zenity ile grafik arayuz (GUI)
# arac.sh --gui ile baslatilir. Asil isi lib/islevler.sh'deki ortak
# fonksiyonlar yapar; bu dosya sadece soru sorar ve sonucu gosterir.

GUI_BASLIK="Pardus Sistem Bilgi Aracı"

# Verilen komutu calistirir ve sonucu pencerede gosterir.
# Hata olursa hata penceresi, esik asildiysa once uyari penceresi acilir.
# Kullanim: gui_goster "Pencere basligi" komut [parametreler...]
gui_goster() {
    local baslik="$1"
    shift
    local gecici kod

    gecici=$(mktemp) || { hata_ver "Geçici dosya oluşturulamadı"; return 1; }

    "$@" > "$gecici" 2>&1
    kod=$?
    log_yaz "BILGI" "GUI: '$baslik' gösterildi (çıkış kodu: $kod)"

    if [ "$kod" -ne 0 ]; then
        zenity --error --title="$baslik" --width=450 \
               --text="$(cat "$gecici")" 2>/dev/null
    else
        if grep -q '^UYARI' "$gecici"; then
            zenity --warning --title="Eşik değeri aşıldı" --width=450 \
                   --text="$(grep '^UYARI' "$gecici")" 2>/dev/null
        fi
        zenity --text-info --title="$GUI_BASLIK - $baslik" \
               --filename="$gecici" --font="Monospace 10" \
               --width=820 --height=520 2>/dev/null
    fi

    rm -f "$gecici"
    return "$kod"
}

# Ana menu dongusu
gui_baslat() {
    local secim yol siralama zaman

    while true; do
        secim=$(zenity --list --title="$GUI_BASLIK" \
            --text="Bir işlem seçin:" \
            --column="No" --column="İşlem" --hide-column=1 \
            --width=420 --height=430 \
            1 "Bellek kullanımı" \
            2 "İşlemci bilgisi" \
            3 "Disk doluluğu" \
            4 "En çok kaynak kullanan süreçler" \
            5 "Rapor oluştur ve kaydet" \
            6 "Cron görevi ekle" \
            7 "Cron görevi kaldır" \
            8 "Cron durumu" \
            9 "Çıkış" 2>/dev/null) || break      # Iptal / pencere kapatma -> cik

        case "$secim" in
            1)
                gui_goster "Bellek" bellek_ozeti
                ;;
            2)
                gui_goster "İşlemci" cpu_ozeti
                ;;
            3)
                yol=$(zenity --file-selection --directory \
                    --title="İncelenecek dizini seçin" --filename="/" 2>/dev/null) || continue
                gui_goster "Disk" disk_ozeti "$yol"
                ;;
            4)
                siralama=$(zenity --list --radiolist --title="Süreçler" \
                    --text="Neye göre sıralansın?" \
                    --column="Seç" --column="Sıralama" \
                    --width=350 --height=220 \
                    TRUE bellek FALSE cpu 2>/dev/null) || continue
                gui_goster "Süreçler" surec_ozeti "$siralama"
                ;;
            5)
                gui_goster "Rapor" rapor_olustur_ve_goster
                ;;
            6)
                zaman=$(zenity --entry --title="Cron" \
                    --text="Rapor zamanı (dakika saat gün ay haftagünü):" \
                    --entry-text="$CRON_ZAMANI" 2>/dev/null) || continue
                gui_goster "Cron" cron_ekle "$zaman"
                ;;
            7)
                if zenity --question --title="Cron" \
                       --text="Cron görevi kaldırılsın mı?" 2>/dev/null; then
                    gui_goster "Cron" cron_kaldir
                fi
                ;;
            8)
                gui_goster "Cron" cron_durumu
                ;;
            9)
                break
                ;;
        esac
    done

    log_yaz "BILGI" "GUI kapatıldı"
}