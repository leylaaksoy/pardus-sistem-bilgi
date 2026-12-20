#!/bin/bash
# lib/islevler.sh - arac.sh ve tum arayuzlerin (CLI, TUI, GUI) kullandigi
# ortak fonksiyonlar. Bu dosya tek basina calistirilmaz; arac.sh tarafindan
# "source" komutuyla yuklenir.


# Sayilarda ondalik ayirac nokta olsun (Turkce ayarda virgul olur;
# awk ve sort bu yuzden yanlis hesap yapabilir)
export LC_NUMERIC=C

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


# ------------------------------------------------------------------
# C ciktisini isleme
# ------------------------------------------------------------------

# ANAHTAR:deger satirlarindan istenen anahtarin degerini verir.
# Deger ':' icerse bile (ornek: islemci modeli) tamami alinir.
# Kullanim: deger_al ANAHTAR "$cikti"
deger_al() {
    printf '%s\n' "$2" | awk -F: -v anahtar="$1" '
        $1 == anahtar { sub(/^[^:]*:/, ""); print; exit }'
}

# KB cinsinden sayiyi okunabilir hale getirir: 1048576 -> "1.0 GB"
kb_cevir() {
    awk -v kb="$1" 'BEGIN {
        if (kb >= 1048576) printf "%.1f GB", kb / 1048576
        else               printf "%.0f MB", kb / 1024
    }'
}

# Deger esigi asiyorsa uyari yazar ve log dosyasina kaydeder.
# Kullanim: esik_kontrol "Bellek" 85 80
esik_kontrol() {
    local ad="$1" deger="$2" esik="$3"
    if [ "$deger" -ge "$esik" ]; then
        echo "UYARI: $ad kullanımı %$deger, eşik değeri (%$esik) aşıldı!"
        log_yaz "UYARI" "$ad kullanımı %$deger (eşik %$esik)"
    fi
}

# ------------------------------------------------------------------
# Ozetler (CLI, TUI ve GUI bu fonksiyonlari kullanir)
# ------------------------------------------------------------------

bellek_ozeti() {
    local c toplam kullanilan yuzde swap_toplam swap_kullanilan
    c=$(c_calistir bellek) || return 1

    toplam=$(deger_al BELLEK_TOPLAM_KB "$c")
    kullanilan=$(deger_al BELLEK_KULLANILAN_KB "$c")
    yuzde=$(deger_al BELLEK_KULLANIM_YUZDE "$c")
    swap_toplam=$(deger_al SWAP_TOPLAM_KB "$c")
    swap_kullanilan=$(deger_al SWAP_KULLANILAN_KB "$c")

    echo "=== BELLEK ==="
    echo "Kullanılan : $(kb_cevir "$kullanilan") / $(kb_cevir "$toplam") (%$yuzde)"
    echo "Swap       : $(kb_cevir "$swap_kullanilan") / $(kb_cevir "$swap_toplam")"
    esik_kontrol "Bellek" "$yuzde" "$BELLEK_ESIK"
}

cpu_ozeti() {
    local c kullanim
    c=$(c_calistir cpu) || return 1
    kullanim=$(deger_al CPU_KULLANIM_YUZDE "$c")

    echo "=== İŞLEMCİ ==="
    echo "Model      : $(deger_al CPU_MODEL "$c")"
    echo "Çekirdek   : $(deger_al CPU_CEKIRDEK "$c")"
    echo "Kullanım   : %$kullanim"
    echo "Yük (1/5/15 dk): $(deger_al YUK_1DK "$c") / $(deger_al YUK_5DK "$c") / $(deger_al YUK_15DK "$c")"
    echo "Açık kalma : $(deger_al CALISMA_SURESI "$c")"
    esik_kontrol "İşlemci" "$kullanim" "$CPU_ESIK"
}

# Kullanim: disk_ozeti [yol]   (varsayilan: /)
disk_ozeti() {
    local yol="${1:-/}"
    local c yuzde

    if [ ! -e "$yol" ]; then
        hata_ver "Böyle bir yol yok: $yol"
        return 1
    fi
    c=$(c_calistir disk "$yol") || return 1
    yuzde=$(deger_al DISK_KULLANIM_YUZDE "$c")

    echo "=== DİSK ($yol) ==="
    echo "Kullanılan : $(kb_cevir "$(deger_al DISK_KULLANILAN_KB "$c")") / $(kb_cevir "$(deger_al DISK_TOPLAM_KB "$c")") (%$yuzde)"
    echo "Boş        : $(kb_cevir "$(deger_al DISK_BOS_KB "$c")")"
    echo "Inode      : $(deger_al INODE_KULLANILAN "$c") / $(deger_al INODE_TOPLAM "$c") (%$(deger_al INODE_KULLANIM_YUZDE "$c"))"
    esik_kontrol "Disk ($yol)" "$yuzde" "$DISK_ESIK"
}

# En cok kaynak kullanan surecleri tablo olarak verir.
# Kullanim: surec_ozeti [bellek|cpu]   (varsayilan: bellek)
surec_ozeti() {
    local siralama="${1:-bellek}"
    local sutun baslik ham

    case "$siralama" in
        bellek) sutun=5; baslik="BELLEK" ;;
        cpu)    sutun=6; baslik="İŞLEMCİ SÜRESİ" ;;
        *)
            hata_ver "Geçersiz sıralama: '$siralama' (bellek veya cpu olmalı)"
            return 1
            ;;
    esac

    ham=$(c_calistir surec) || return 1

    echo "=== EN ÇOK $baslik KULLANAN $SUREC_SAYISI SÜREÇ ==="
    printf '%-7s %-10s %-5s %10s %10s  %s\n' "PID" "KULLANICI" "DURUM" "BELLEK" "CPU(sn)" "AD"

    # Pipe zinciri: surec satirlarini sec -> sirala -> ilk N -> bicimlendir
    printf '%s\n' "$ham" \
        | grep -E '^SUREC:[0-9]+:' \
        | sort -t: -k"$sutun" -nr \
        | head -n "$SUREC_SAYISI" \
        | awk -F: '{
              ad = $7
              for (i = 8; i <= NF; i++) ad = ad ":" $i   # adda ":" varsa birlestir
              printf "%-7s %-10s %-5s %7.1f MB %10.1f  %s\n",
                     $2, $3, $4, $5 / 1024, $6 / 1000, ad
          }'

    echo "Toplam süreç: $(deger_al SUREC_SAYISI "$ham")"
}

# ------------------------------------------------------------------
# Rapor
# ------------------------------------------------------------------

# Tum ozetleri tarihli bir rapor dosyasina yazar, dosya yolunu ekrana verir.
rapor_olustur() {
    local zaman dosya
    zaman=$(date '+%Y%m%d_%H%M%S')
    dosya="$RAPOR_DIZINI/rapor_$zaman.txt"

    {
        echo "PARDUS SİSTEM BİLGİ RAPORU"
        echo "Tarih      : $(date '+%d.%m.%Y %H:%M:%S')"
        echo "Bilgisayar : $(hostname)"
        echo "Kullanıcı  : $(whoami)"
        echo
        bellek_ozeti
        echo
        cpu_ozeti
        echo
        disk_ozeti /
        echo
        surec_ozeti bellek
    } > "$dosya"

    if [ ! -s "$dosya" ]; then
        hata_ver "Rapor oluşturulamadı: $dosya"
        return 1
    fi

    log_yaz "BILGI" "Rapor oluşturuldu: $dosya"
    echo "$dosya"
}


# Rapor olusturur, icerigini ve kaydedildigi yeri ekrana yazar.
# CLI, TUI ve GUI uc kip de bunu kullanir.
rapor_olustur_ve_goster() {
    local dosya
    dosya=$(rapor_olustur) || return 1
    cat "$dosya"
    echo
    echo "Rapor kaydedildi: $dosya"
}


# ------------------------------------------------------------------
# Cron ile zamanlama
# ------------------------------------------------------------------

# Bu aracin crontab satirini digerlerinden ayirmak icin kullanilan isaret
CRON_ISARETI="# pardus-sistem-bilgi-raporu"

# Rapor uretme islevini crontab'a ekler. Zaten varsa yenisiyle degistirir.
# Kullanim: cron_ekle ["dakika saat gun ay haftagunu"]
cron_ekle() {
    local zaman="${1:-$CRON_ZAMANI}"
    local satir mevcut

    bagimlilik_kontrol crontab || return 1

    # Zaman 5 alandan olusmali (regex: bosluksuz parca + bosluk, 4 kez, + son parca)
    if ! [[ "$zaman" =~ ^([^[:space:]]+[[:space:]]+){4}[^[:space:]]+$ ]]; then
        hata_ver "Geçersiz cron zamanı: '$zaman' (5 alan olmalı, örnek: \"0 * * * *\")"
        return 1
    fi

    satir="$zaman $PROJE_DIZINI/arac.sh --rapor > /dev/null 2>&1 $CRON_ISARETI"

    # Mevcut crontab'dan bizim eski satirimizi cikar, digerlerini koru
    mevcut=$(crontab -l 2>/dev/null | grep -v -F "$CRON_ISARETI")

    if ! { [ -n "$mevcut" ] && printf '%s\n' "$mevcut"; printf '%s\n' "$satir"; } | crontab -; then
        hata_ver "crontab güncellenemedi"
        return 1
    fi

    if ! systemctl is-active --quiet cron 2>/dev/null; then
        echo "UYARI: cron servisi çalışmıyor görünüyor, görev zamanında çalışmayabilir."
        log_yaz "UYARI" "cron servisi aktif değil"
    fi

    log_yaz "BILGI" "Cron görevi eklendi: $zaman"
    echo "Cron görevi eklendi: '$zaman' zamanında rapor oluşturulacak."
}

# Bu aracin cron gorevini kaldirir, diger cron gorevlerine dokunmaz.
cron_kaldir() {
    local kalan

    bagimlilik_kontrol crontab || return 1

    if ! crontab -l 2>/dev/null | grep -q -F "$CRON_ISARETI"; then
        echo "Kaldırılacak cron görevi bulunamadı."
        return 0
    fi

    kalan=$(crontab -l 2>/dev/null | grep -v -F "$CRON_ISARETI")

    if [ -z "$kalan" ]; then
        crontab -r                                # baska gorev yoksa crontab'i tamamen sil
    else
        printf '%s\n' "$kalan" | crontab -        # sadece bizim satirimiz silinir
    fi || { hata_ver "crontab güncellenemedi"; return 1; }

    log_yaz "BILGI" "Cron görevi kaldırıldı"
    echo "Cron görevi kaldırıldı."
}

# Cron gorevinin ekli olup olmadigini gosterir.
cron_durumu() {
    local satir
    satir=$(crontab -l 2>/dev/null | grep -F "$CRON_ISARETI")
    if [ -n "$satir" ]; then
        echo "Cron görevi EKLİ:"
        echo "  $satir"
    else
        echo "Cron görevi ekli değil."
    fi
}