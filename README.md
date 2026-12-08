# Otomobil Montaj Hattı Dijital İkizi

**MATLAB / Simulink / Stateflow ile üç robotlu otomobil montaj hattı simülasyonu**

*A digital twin of a car assembly line with three custom 6-axis robot arms: door installation, spot welding and camera-based quality inspection, built with MATLAB, Simulink and Stateflow.*

![Montaj hattının 3B görünümü](docs/img/hat_genel.png)

Bir otomobil fabrikasındaki küçük bir montaj hattı baştan sona bilgisayarda modellenmiştir. Kapısı eksik bir SUV gövdesi konveyörle hatta girer ve üç istasyondan geçer:

1. **İstasyon 1:** Robot 1, 15 kg'lık kapıyı raftan alıp gövdeye takar.
2. **İstasyon 2:** Robot 2, kapıyı kenarlarından 8 punta kaynakla sabitler.
3. **İstasyon 3:** Robot 3, kamerasıyla kapıyı tarar, fotoğraf çeker ve görüntü işlemeyle kalite kararı verir.

Robotlar hazır bir modelden alınmamıştır. Denavit–Hartenberg parametreleriyle sıfırdan tasarlanmıştır.

## Özellikler

| Adım | İçerik |
|---|---|
| **1. Kinematik dijital ikiz** | Kendi tasarımı 6 eksenli robot, ters kinematik, düz çizgi hareket (MoveL), detaylı 3B robot / araba / fabrika sahnesi |
| **2. Simulink fizik modeli** | Robot dinamiği `M(q)q̈ + C(q,q̇)q̇ + G(q) = τ − Bq̇`, 100 Hz dijital kontrolcü, iki kontrolcünün karşılaştırması (PID + yerçekimi kompanzasyonu ve hesaplanmış tork), konveyör dinamiği, Stateflow hat yöneticisi |
| **3. Görüntü işleme ile kalite kontrol** | Robot kamerasından canlı görüntü, HSV renk ayrıştırma, bağlantılı bileşen analiziyle kaynak sayımı, hatalı araba senaryosu |
| **4. İnsan–robot güvenliği** | Lazer alan tarayıcı (uyarı alanında %25 hız), ışık perdesi (koruyucu durdurma), Stateflow güvenlik denetleyicisi, hız sınırlayıcı |

## Hızlı başlangıç

1. Depoyu indir: `git clone https://github.com/Furkn17/montaj-hatti-dijital-ikiz.git`
2. MATLAB'da klasörü aç ve `PROJE_CALISTIR.m` dosyasını düzenle.
3. Dosyanın başındaki `SECIM` sayısını seçip çalıştır (F5):

| SECIM | Senaryo | Süre |
|---|---|---|
| 1 | 3B montaj hattı ve kamerayla kalite kontrol | ~50 s |
| 2 | Hatalı araba: kaynak tabancası arızalanır, kamera eksik kaynağı bulur, araba RED edilir | ~50 s |
| 3 | Simulink fizik modeli, iki kontrolcünün karşılaştırması ve güvenlik senaryosu | ~5–6 dk |
| 4 | Kayıtlı Simulink sonuçlarını hızlıca oynatır (önce bir kez SECIM 3 çalıştırılmalı) | ~1 dk |
| 5 | Tek robotun yakından görünümü, 6 eklem sırayla hareket eder | ~20 s |
| 6 | Simulink modelini kurar ve açar (simülasyon çalışmaz) | birkaç s |

`VIDEO = true` yapılırsa seçilen senaryonun animasyonu `.mp4` olarak kaydedilir.

> Simulink modeli (`fabrika_adim2.slx`) depoda yoktur. `simulink_2_model_olustur.m` dosyası modeli her çalıştırmada blok blok sıfırdan kurar.

## Gereksinimler

- MATLAB **R2026b** ile test edildi (yakın sürümlerde de çalışması beklenir)
- Simulink
- Stateflow
- Robotics System Toolbox
- Image Processing Toolbox
- Simulink'in MATLAB Function bloklarını derleyebilmesi için bir C derleyicisi (Windows'ta MinGW-w64 ile test edildi: `mex -setup C`)

## Sonuçlar

### Kontrolcü karşılaştırması

Uç noktası (TCP) konum hatası, güvenlik senaryosu öncesi tam hat koşusu (çevrim süresi 55,5 s):

| Robot | Maks. hata PID+G | Maks. hata hesaplanmış tork | RMS PID+G | RMS hesaplanmış tork | Enerji (kJ) |
|---|---|---|---|---|---|
| R1 · kapı (+15 kg) | 118,0 mm | **10,9 mm** | 17,2 mm | **1,0 mm** | 0,96 → 0,78 |
| R2 · kaynak | 25,8 mm | **15,3 mm** | 5,1 mm | **2,4 mm** | 0,79 → 0,71 |
| R3 · kamera | 38,4 mm | **7,8 mm** | 4,7 mm | **1,3 mm** | 0,50 → 0,48 |

Hesaplanmış tork, robot kapıyı taşırken en büyük hatayı yaklaşık **11 kat** azaltır. PID robotun kütlesini ve hareketten doğan kuvvetleri bilmediği için hatayı oluştuktan sonra düzeltir. Hesaplanmış tork ise gereken torku dinamik modelden önceden hesaplar.

![Takip hatası](docs/img/takip_hatasi.png)

### Kalite kontrol

| Normal araba: 8/8 kaynak, BAŞARILI | Kaynak tabancası arızası: 7/8 kaynak, RED |
|---|---|
| ![Başarılı](docs/img/analiz_ok.png) | ![Red](docs/img/analiz_red.png) |

### Güvenlik senaryosu

Bir bakım operatörü Robot 2 kaynak yaparken hücreye girer:

- **Uyarı alanı:** Robot tabanına 2 m'den fazla yaklaştığında robot %25 hıza düşer.
- **Işık perdesi:** Bakım kapısındaki perdeyi geçtiğinde robot durur.
- **Yeniden başlama:** Operatör çıktıktan 2 saniye sonra robot kaldığı yerden devam eder.

Hat çevrim süresi 55,5 s'den yaklaşık 64 s'ye çıkar.

![Güvenlik](docs/img/guvenlik.png)

## Simulink modeli

![Simulink modeli](docs/img/simulink_model.png)

## Dosyalar

Dosya adları `grup_sıra_ad` biçimindedir; MATLAB'in Current Folder penceresinde aynı gruptaki dosyalar alt alta sıralanır. Her dosyanın başında grubunu, görevini ve onu kullanan dosyaları anlatan bir başlık vardır.

| Grup | Dosya | Görevi |
|---|---|---|
| Başlangıç | `PROJE_CALISTIR.m` | Tüm senaryoların tek giriş noktası |
| Dünya | `dunya_1_fabrika_ortam.m` | Fabrika ortamı: zemin, konveyör, çitler, ışık perdesi, dolaplar, ışık kuleleri, kapı rafı |
| | `dunya_2_araba.m` | SUV gövdesi |
| | `dunya_3_kapi.m`, `dunya_4_kapi_profili.m` | Taşınan kapı ve kapının şekli |
| | `dunya_5_operator.m` | Güvenlik senaryosundaki bakım operatörü |
| | `dunya_6_sahne_oynat.m` | 3B sahne ve animasyon: canlı kamera, kalite analizi paneli, güvenlik görselleri, bilgi paneli |
| Çizim araçları | `cizim_1_kutu.m` … `cizim_5_stil.m` | Kutu, silindir, ekstrüzyon, kapsül ve malzeme ayarı |
| Robot | `robot_1_model.m` | Robotun DH modeli, kütleleri ve ataletleri (`rigidBodyTree`) |
| | `robot_2_yuklu_modeller.m` | Boş ve 15 kg kapı taşıyan robot modelleri |
| | `robot_3_gorsel_olustur.m`, `robot_4_gorsel_guncelle.m` | Detaylı 3B robot gövdesi ve her karede güncellenmesi |
| | `robot_5_onizleme.m` | Tek robotu yakından gösterir |
| Kinematik (Adım 1) | `kinematik_1_hat_plani.m` | Ters kinematik, düz çizgi yollar, hattın zaman çizelgesi |
| Simulink (Adım 2 ve 4) | `simulink_1_hazirlik.m` | Robot programları, konveyör, güvenlik ve simülasyon parametreleri |
| | `simulink_2_model_olustur.m` | Simulink modelini (alt sistemler, Stateflow şemaları, güvenlik zinciri, kayıt) koddan kurar |
| | `simulink_3_calistir.m` | Simülasyonu iki kontrolcüyle çalıştırır, tablo ve grafikleri üretir |
| | `simulink_4_robot_dinamigi.m` | İleri dinamik (Simulink "Robot Dinamiği" bloğu) |
| | `simulink_5_kontrolcu.m`, `simulink_6_kontrol_parametreleri.m` | PID + G ve hesaplanmış tork kontrolcüleri, kazançlar, tork sınırları |
| Görüntü işleme (Adım 3) | `goruntu_1_kalite_analiz.m` | Kamera fotoğrafında kapı ve kaynak kontrolü |

## Lisans

[MIT](LICENSE) © 2026 Furkan Yılmaz
