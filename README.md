# Pardus Sistem Bilgi Aracı

BLM0365 Linux Araçları ve Kabuk Programlama – 2026-2027 Güz Dönemi Projesi
**Modül 3.8: C Destekli Sistem Bilgi Aracı**

Bellek, işlemci, disk ve süreç bilgilerini **C ile yazılmış bir programla** toplayan, bu çıktıyı **Bash betiğiyle** işleyip
**GUI (Zenity)**, **TUI (whiptail)** ve **arayüzsüz CLI** kiplerinde gösteren, raporu **cron** ile zamanlanabilen bir
sistem yönetim aracı. PARDUS 25 üzerinde geliştirilmiş ve test edilmiştir.

🎬 **Tanıtım videosu:** https://youtu.be/pKi91doBB3U

---

## İçindekiler
1. [Özellikler](#özellikler)
2. [Mimari](#mimari)
3. [Bağımlılıklar](#bağımlılıklar)
4. [Kurulum](#kurulum)
5. [Kullanım](#kullanım)
6. [Ayarlar](#ayarlar)
7. [C programı](#c-programı)
8. [Zorunlu özellikler tablosu](#zorunlu-özellikler-tablosu)
9. [Modül maddeleri](#modül-maddeleri)

---

## Özellikler
- **Bellek:** toplam / kullanılan / kullanılabilir bellek, swap (`/proc/meminfo`)
- **İşlemci:** model, çekirdek sayısı, anlık kullanım yüzdesi, 1/5/15 dk yük, açık kalma süresi (`/proc/cpuinfo`, `/proc/stat`, `/proc/loadavg`, `/proc/uptime`)
- **Disk:** istenen yolun disk ve inode doluluğu (`statvfs()` sistem çağrısı)
- **Süreçler:** `/proc` dizini taranarak en çok bellek veya CPU kullanan süreçler
- **Rapor:** tüm bilgilerin tarihli dosyaya kaydedilmesi (`raporlar/rapor_YYYYAAGG_SSDDSS.txt`)
- **Eşik uyarısı:** bellek, CPU veya disk kullanımı ayarlanan eşiği aşınca uyarı (GUI'de uyarı penceresi)
- **Cron:** rapor işlevini crontab'a ekleme / kaldırma; kullanıcının diğer cron görevlerine dokunulmaz
- **Log:** tüm işlemler ve hatalar tarih bilgisiyle `loglar/arac.log` dosyasına yazılır
- **Üç kip, tek kod:** GUI, TUI ve CLI aynı Bash fonksiyonlarını çağırır

## Mimari

```
pardus-sistem-bilgi/
├── src/               C kaynak kodları
│   ├── main.c         Alt komutlar (bellek, cpu, disk, surec, hepsi, yardim)
│   ├── bilgi.h        Fonksiyon bildirimleri
│   ├── bellek.c       /proc/meminfo
│   ├── cpu.c          /proc/cpuinfo, /proc/stat, /proc/loadavg, /proc/uptime
│   ├── disk.c         statvfs()
│   └── surec.c        opendir/readdir ile /proc/PID/stat
├── Makefile           gcc ile derleme
├── arac.sh            Giriş noktası: kip ve işlem seçimi
├── arac.conf          Ayarlar
├── lib/
│   ├── islevler.sh    Ortak fonksiyonlar (ayar, log, kontrol, özet, rapor, cron)
│   ├── tui.sh         whiptail arayüzü
│   └── gui.sh         Zenity arayüzü
├── raporlar/          Üretilen raporlar
├── loglar/            Log dosyası
└── ekran_goruntuleri/ README görselleri
```

**Veri akışı:**

```
C programı (./bilgi)          Bash (lib/islevler.sh)              Arayüz
─────────────────────         ──────────────────────              ───────────────
/proc, statvfs()  ──►  ANAHTAR:değer  ──►  awk / grep / sort  ──►  CLI  (terminal)
                       satırları           özet + eşik kontrolü    TUI  (whiptail)
                                                                   GUI  (Zenity)
                                                                   Rapor dosyası / cron
```

## Bağımlılıklar

| Paket | Kullanım amacı |
|---|---|
| `gcc`, `make` | C programını derlemek |
| `zenity` | GUI kipi |
| `whiptail` | TUI kipi |
| `cron` | Zamanlanmış rapor |
| `git` | Depoyu indirmek |

`awk`, `grep`, `sort`, `head` Pardus'ta hazır gelir. Araç her çalıştığında bağımlılıkları kontrol eder, eksik varsa kurulum komutunu gösterir.

## Kurulum

```bash
# 1) Bağımlılıkları kur
sudo apt update
sudo apt install -y gcc make zenity whiptail cron git

# 2) Depoyu indir
git clone https://github.com/leylaaksoy/pardus-sistem-bilgi.git
cd pardus-sistem-bilgi

# 3) C programını derle (araç ilk çalıştığında kendisi de derler)
make

# 4) Çalıştırma izni ver ve kontrol et
chmod +x arac.sh
./arac.sh --kontrol
```

## Kullanım

```
./arac.sh <seçenek> [parametre]
```

| Seçenek | Açıklama |
|---|---|
| `--gui` | Grafik arayüz (Zenity) |
| `--tui` | Terminal arayüzü (whiptail) |
| `--bellek` | Bellek ve swap kullanımı |
| `--cpu` | İşlemci bilgisi ve yük |
| `--disk [yol]` | Disk ve inode doluluğu (varsayılan: `/`) |
| `--surec [bellek\|cpu]` | En çok kaynak kullanan süreçler |
| `--rapor` | Tüm bilgileri tarihli rapor dosyasına kaydeder |
| `--cron-ekle ["zaman"]` | Rapor işlevini cron'a ekler |
| `--cron-kaldir` | Cron görevini kaldırır |
| `--cron-durum` | Cron görevinin durumunu gösterir |
| `--kontrol` | Ayarları ve bağımlılıkları gösterir |
| `--yardim`, `-h` | Kullanım bilgisi |

### CLI kipi (arayüzsüz)

```bash
./arac.sh --bellek
./arac.sh --disk /home
./arac.sh --surec cpu
./arac.sh --rapor
```

![CLI çıktısı](ekran_goruntuleri/cli_ornek.png)

### TUI kipi (whiptail)

```bash
./arac.sh --tui
```
Ok tuşlarıyla gezilir, **Enter** ile seçilir, **Esc** ile geri dönülür.

![TUI ana menü](ekran_goruntuleri/tui_menu.png)

![TUI süreç listesi](ekran_goruntuleri/tui_surecler.png)

### GUI kipi (Zenity)

```bash
./arac.sh --gui
```

![GUI ana menü](ekran_goruntuleri/gui_menu.png)

![GUI süreç listesi](ekran_goruntuleri/gui_surecler.png)

Eşik aşıldığında uyarı penceresi gösterilir:

![GUI eşik uyarısı](ekran_goruntuleri/gui_uyari.png)

### Cron ile zamanlama

```bash
./arac.sh --cron-ekle              # arac.conf'taki zaman (varsayılan: her saat başı)
./arac.sh --cron-ekle "*/30 * * * *"   # her 30 dakikada bir
./arac.sh --cron-durum
./arac.sh --cron-kaldir
```
Eklenen satır `# pardus-sistem-bilgi-raporu` işaretiyle ayırt edilir; kaldırırken sadece bu satır silinir.

### Log örneği

```
2026-12-19 21:57:22 [BILGI] Araç başlatıldı (parametreler: --disk /olmayan)
2026-12-19 21:57:22 [HATA] Böyle bir yol yok: /olmayan
2026-12-19 21:57:22 [BILGI] İşlem bitti: --disk (çıkış kodu: 1)
```

### Çıkış kodları

| Kod | Anlamı |
|---|---|
| `0` | Başarılı |
| `1` | Hata (bilgi okunamadı, eksik bağımlılık, izin yok, geçersiz ayar) |
| `2` | Hatalı kullanım (bilinmeyen seçenek / parametre) |

## Ayarlar

Ayarlar `arac.conf` dosyasından okunur. Her değer **ortam değişkeniyle** de verilebilir; ortam değişkeni dosyadakini ezer.

| Ayar | Varsayılan | Açıklama |
|---|---|---|
| `RAPOR_DIZINI` | `raporlar` | Raporların yazılacağı dizin |
| `LOG_DOSYASI` | `loglar/arac.log` | Log dosyası |
| `BELLEK_ESIK` | `80` | Bellek uyarı eşiği (%) |
| `CPU_ESIK` | `90` | İşlemci uyarı eşiği (%) |
| `DISK_ESIK` | `85` | Disk uyarı eşiği (%) |
| `SUREC_SAYISI` | `10` | Listelenecek süreç sayısı |
| `CRON_ZAMANI` | `0 * * * *` | Cron zamanı |

```bash
BELLEK_ESIK=50 ./arac.sh --bellek               # eşiği geçici olarak değiştir
ARAC_AYAR_DOSYASI=/yol/baska.conf ./arac.sh --rapor   # başka ayar dosyası kullan
```
Eşik değerleri 1-100 arası tam sayı değilse araç çalışmaz ve hangi ayarın hatalı olduğunu söyler.

## C programı

C programı tek başına da kullanılabilir:

```bash
./bilgi yardim
./bilgi bellek
./bilgi cpu
./bilgi disk /home
./bilgi surec
./bilgi hepsi
```

Çıktı, Bash'in kolay işleyebilmesi için `ANAHTAR:değer` biçimindedir:

```
BELLEK_TOPLAM_KB:5997720
BELLEK_KULLANIM_YUZDE:17
SUREC:1:root:S:14412:1750:systemd
```
Süreç satırı biçimi: `SUREC:pid:kullanici:durum:bellek_kb:cpu_ms:ad`

Çıkış kodları: `0` başarılı, `1` bilgi okunamadı, `2` hatalı kullanım. Hata mesajları `stderr`'e yazılır.

## Zorunlu özellikler tablosu

| No | Özellik | Dosya | Satır | Açıklama |
|---|---|---|---|---|
| 1 | Üç çalışma kipi | `arac.sh` | 65, 75, 85–97 | `--gui` (Zenity), `--tui` (whiptail), `--bellek`/`--rapor`/… (CLI); kip parametreyle seçilir |
|   |   | `lib/gui.sh`, `lib/tui.sh` | tamamı | Arayüzler sadece `lib/islevler.sh` fonksiyonlarını çağırır |
| 2 | Cron ile zamanlama | `lib/islevler.sh` | 332, 364 | `cron_ekle`, `cron_kaldir` |
| 3 | Log tutma (`>>`, `2>>`) | `lib/islevler.sh` | 77–80, 135 | `log_yaz` tarihli satırı `>>` ile, C programının hataları `2>>` ile log dosyasına yazılır |
| 4 | Fonksiyonlar | `lib/islevler.sh` | 77, 332, 364 … | 20'den fazla fonksiyon (ör. `log_yaz`, `bagimlilik_kontrol`, `surec_ozeti`, `rapor_olustur`,