#!/bin/bash
# lib/islevler.sh - arac.sh ve tum arayuzlerin (CLI, TUI, GUI) kullandigi
# ortak fonksiyonlar. Bu dosya tek basina calistirilmaz; arac.sh tarafindan
# "source" komutuyla yuklenir.

# ------------------------------------------------------------------
# Ayarlar
# ------------------------------------------------------------------

# arac.conf dosyasini okur, yollari tam yola cevirir, degerleri dogrular.
ayarlari_yukle() {
    local ayar_dosyasi="${ARAC_AYAR_DOSYASI:-$PROJE_DIZINI/arac.conf}"

    if [ ! -f "$ayar_dosyasi" ]; then
        echo "HATA: Ayar dosyası bulunamadı: $ayar_dosyasi" >&2
        return 1
    fi
    if [ ! -r "$ayar_dosyasi" ]; then
        echo "HATA: Ayar dosyası okunamıyor (okuma izni yok): $ayar_dosyasi" >&2
        return 1
    fi

    # shellcheck source=/dev/null
    source "$ayar_dosyasi"

    # Goreli yollari proje dizinine gore tam yola cevir.
    # (cron araci baska bir dizinden calistirdiginda da dogru yere yazilsin)
    [[ "$RAPOR_DIZINI" != /* ]] && RAPOR_DIZINI="$PROJE_DIZINI/$RAPOR_DIZINI"
    [[ "$LOG_DOSYASI"  != /* ]] && LOG_DOSYASI="$PROJE_DIZINI/$LOG_DOSYASI"
    BILGI_PROGRAMI="$PROJE_DIZINI/bilgi"

    # Esik degerleri 1-100 arasi tam sayi olmali
    local ad deger
    for ad in BELLEK_ESIK CPU_ESIK DISK_ESIK; do
        deger="${!ad}"
        if ! [[ "$deger" =~ ^[0-9]+$ ]] || [ "$deger" -lt 1 ] || [ "$deger" -gt 100 ]; then
            echo "HATA: $ad değeri geçersiz: '$deger' (1-100 arası tam sayı olmalı)" >&2
            return 1
        fi
    done

    if ! [[ "$SUREC_SAYISI" =~ ^[0-9]+$ ]] || [ "$SUREC_SAYISI" -lt 1 ]; then
        echo "HATA: SUREC_SAYISI değeri geçersiz: '$SUREC_SAYISI' (pozitif tam sayı olmalı)" >&2
        return 1
    fi

    return 0
}

# Rapor ve log dizinlerini olusturur, yazma izni olup olmadigini kontrol eder.
dizinleri_hazirla() {
    local dizin
    for dizin in "$RAPOR_DIZINI" "$(dirname "$LOG_DOSYASI")"; do
        if ! mkdir -p "$dizin" 2>/dev/null; then
            echo "HATA: Dizin oluşturulamadı: $dizin" >&2
            return 1
        fi
        if [ ! -w "$dizin" ]; then
            echo "HATA: Bu dizine yazma izniniz yok: $dizin" >&2
            return 1
        fi
    done
    return 0
}

# ------------------------------------------------------------------
# Log
# ------------------------------------------------------------------

# Kullanim: log_yaz SEVIYE mesaj...
# Ornek:    log_yaz BILGI "Rapor olusturuldu"
log_yaz() {
    local seviye="$1"
    shift
    echo "$(date '+%Y-%m-%d %H:%M:%S') [$seviye] $*" >> "$LOG_DOSYASI"
}

# Hata mesajini hem ekrana (stderr) hem log dosyasina yazar.
hata_ver() {
    echo "HATA: $*" >&2
    log_yaz "HATA" "$*"
}

# ------------------------------------------------------------------
# Kontroller
# ------------------------------------------------------------------

# Verilen komutlarin sistemde kurulu olup olmadigini kontrol eder.
# Kullanim: bagimlilik_kontrol gcc make awk
bagimlilik_kontrol() {
    local eksikler=()
    local komut

    for komut in "$@"; do
        if ! command -v "$komut" > /dev/null 2>&1; then
            eksikler+=("$komut")
        fi
    done

    if [ "${#eksikler[@]}" -gt 0 ]; then
        hata_ver "Eksik bağımlılık: ${eksikler[*]}"
        echo "Kurmak için: sudo apt install ${eksikler[*]}" >&2
        return 1
    fi
    return 0
}

# ------------------------------------------------------------------
# C programi
# ------------------------------------------------------------------

# C programini make ile derler. Kaynak degismediyse make hicbir sey yapmaz.
c_programi_hazirla() {
    if ! make -s -C "$PROJE_DIZINI" >> "$LOG_DOSYASI" 2>&1; then
        hata_ver "C programı derlenemedi, ayrıntılar log dosyasında: $LOG_DOSYASI"
        return 1
    fi
    if [ ! -x "$BILGI_PROGRAMI" ]; then
        hata_ver "C programı bulunamadı veya çalıştırılamıyor: $BILGI_PROGRAMI"
        return 1
    fi
    return 0
}

# C programini verilen komutla calistirir, ciktisini ekrana verir.
# Hata ciktisi (stderr) log dosyasina eklenir.
# Kullanim: c_calistir bellek   |   c_calistir disk /home
c_calistir() {
    local cikti kod
    cikti=$("$BILGI_PROGRAMI" "$@" 2>> "$LOG_DOSYASI")
    kod=$?
    if [ "$kod" -ne 0 ]; then
        hata_ver "bilgi $* komutu başarısız oldu (çıkış kodu: $kod)"
        return "$kod"
    fi
    printf '%s\n' "$cikti"
}

# ------------------------------------------------------------------
# Baslangic
# ------------------------------------------------------------------

# Arac her calistiginda once bu fonksiyon cagrilir.
baslangic_hazirligi() {
    ayarlari_yukle    || return 1
    dizinleri_hazirla || return 1
    bagimlilik_kontrol make gcc awk grep sort head || return 1
    c_programi_hazirla || return 1
    log_yaz "BILGI" "Araç başlatıldı (parametreler: ${*:-yok})"
    return 0
}