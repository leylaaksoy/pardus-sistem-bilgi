#!/bin/bash
# lib/tui.sh - whiptail ile terminal arayuzu (TUI)
# arac.sh --tui ile baslatilir. Asil isi lib/islevler.sh'deki ortak
# fonksiyonlar yapar; bu dosya sadece soru sorar ve sonucu gosterir.

TUI_BASLIK="Pardus Sistem Bilgi Aracı"

# Verilen komutu calistirir, ciktisini (hatalar dahil) kaydirilabilir
# bir pencerede gosterir.
# Kullanim: tui_goster "Pencere basligi" komut [parametreler...]
tui_goster() {
    local baslik="$1"
    shift
    local gecici kod

    gecici=$(mktemp) || { hata_ver "Geçici dosya oluşturulamadı"; return 1; }

    "$@" > "$gecici" 2>&1
    kod=$?
    log_yaz "BILGI" "TUI: '$baslik' gösterildi (çıkış kodu: $kod)"

    whiptail --title "$baslik" --scrolltext --textbox "$gecici" 22 90
    rm -f "$gecici"
    return "$kod"
}

# Ana menu dongusu
tui_baslat() {
    local secim yol siralama zaman

    while true; do
        secim=$(whiptail --title "$TUI_BASLIK" \
            --menu "Ok tuşlarıyla seçin, Enter ile onaylayın:" 20 70 10 \
            "1" "Bellek kullanımı" \
            "2" "İşlemci bilgisi" \
            "3" "Disk doluluğu" \
            "4" "En çok kaynak kullanan süreçler" \
            "5" "Rapor oluştur ve kaydet" \
            "6" "Cron görevi ekle" \
            "7" "Cron görevi kaldır" \
            "8" "Cron durumu" \
            "9" "Çıkış" \
            3>&1 1>&2 2>&3) || break      # Iptal / Esc -> cik

        case "$secim" in
            1)
                tui_goster "Bellek" bellek_ozeti
                ;;
            2)
                tui_goster "İşlemci" cpu_ozeti
                ;;
            3)
                yol=$(whiptail --title "Disk" \
                    --inputbox "Hangi yolun bulunduğu disk incelensin?" 8 60 "/" \
                    3>&1 1>&2 2>&3) || continue
                tui_goster "Disk" disk_ozeti "$yol"
                ;;
            4)
                siralama=$(whiptail --title "Süreçler" \
                    --radiolist "Neye göre sıralansın? (Boşluk ile seçin)" 12 60 2 \
                    "bellek" "Bellek kullanımı" ON \
                    "cpu"    "İşlemci süresi"   OFF \
                    3>&1 1>&2 2>&3) || continue
                tui_goster "Süreçler" surec_ozeti "$siralama"
                ;;
            5)
                tui_goster "Rapor" rapor_olustur_ve_goster
                ;;
            6)
                zaman=$(whiptail --title "Cron" \
                    --inputbox "Rapor zamanı (dakika saat gün ay haftagünü):" 8 60 "$CRON_ZAMANI" \
                    3>&1 1>&2 2>&3) || continue
                tui_goster "Cron" cron_ekle "$zaman"
                ;;
            7)
                if whiptail --title "Cron" --yesno "Cron görevi kaldırılsın mı?" 8 50; then
                    tui_goster "Cron" cron_kaldir
                fi
                ;;
            8)
                tui_goster "Cron" cron_durumu
                ;;
            9)
                break
                ;;
        esac
    done

    clear
    log_yaz "BILGI" "TUI kapatıldı"
}