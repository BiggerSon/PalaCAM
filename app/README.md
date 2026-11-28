# PalaCAM - Tam Bağımsız VPS ve IP Kamera Güvenlik Sistemi

Selam! Bu proje standart kamera uygulamalarına (özellikle iCee gibi kapalı kutu bulut sistemlerine) ve evde sürekli açık durması gereken Raspberry Pi gibi ekstra yerel donanımlara bağımlı kalmamak için sıfırdan yazıldı. 

Amacımız çok net: A2 model 1080P WiFi IP kameraları doğrudan kendi **VPS sunucumuz** üzerinden yönetmek, gecikmesiz WebRTC yayını almak ve sistemi devralacak kişinin kendi **Yapay Zeka (AI)** modelini araya hiçbir engel girmeden doğrudan sunucuya bağlayabilmesini sağlamak.

---

## 1. Bu Yazılım Ne İşe Yarar ve Neler Var?

İstemci (Flutter) tarafındaki her şey sahte verilerden arındırılmış, gerçek canlı ortama (Production) hazır halde kodlanmıştır:

* **iCee ve Ek Donanım Bağımsızlığı:** Kamera doğrudan yerel ağından aldığı RTSP/ONVIF akışını senin VPS sunucuna basar. Arada başka bir cihaz veya üçüncü parti bulut yoktur.
* **Düşük Gecikmeli WebRTC Canlı İzleme:** VPS üzerinden şifreli (`WSS`) tünel ile anlık, donmayan görüntü aktarımı.
* **Yazılımsal ve Donanımsal PTZ Kontrol:** Yukarı, aşağı, sağ, sol yön kontrolleri, P1/P2 hazır konum hafızaları (Preset), otomatik tur (Patrol) başlatma ve parmak hareketiyle interaktif dijital zoom.
* **Çift Yönlü Ses (İnterkom):** Telefondaki mikrofonu açıp kameranın hoparlöründen karşı tarafa ses iletme ve ortamı dinleme.
* **Çoklu Ekran Matrisi (Grid View):** Tek ekranda 2x2 veya 3x3 düzeninde tüm kameraları aynı anda takip edebilme.
* **Çift Akış Geçişi (Main / Sub Stream):** İnternet hızına veya kota durumuna göre tek tıkla 1080p HD (Main) ve düşük bant genişlikli (Sub) akış arasında geçiş.
* **ONVIF Otomatik Cihaz Tarama:** Ağdaki yeni kameraları IP adresi aramadan otomatik keşfetme ve tek tıkla sisteme dahil etme.
* **Hareket Algılama & Anlık Alarm:** Sunucu veya AI tarafından tetiklenen hareket bildirimlerini anında yakalama.
* **Zamanlanmış Kayıt (Schedule Recording) ve Arşiv:** Belirlenen saat aralıklarında otomatik kayıt alma, canlı yayında ekran görüntüsü (Snapshot) çekme ve geçmiş kayıt arşivini yönetme.
* **Detaylı Yetki Matrisi (Admin / Operatör / İzleyici):** Sisteme giren kişinin rolüne göre kamera silme, PTZ oynatma veya kamerayı uzaktan yeniden başlatma (Reboot) yetkilerini kısıtlama.

---

## 2. Kuruluma Başlamadan Önce Neler Lazım? (Gereksinimler)

Yazılımı çalıştırmadan önce elinde şu altyapının hazır olması gerekiyor:

1. **VPS Sunucu:** 
   * İşletim Sistemi: Ubuntu 22.04 LTS (Önerilen)
   * Donanım: Minimum 2 vCPU, 4 GB RAM (Eğer üzerine ağır bir AI modeli de koşulacaksa GPU'lu veya yüksek CPU'lu bir sunucu seçilmeli).
   * Ağ: Statik (Sabit) IP adresi ve SSL sertifikası (WSS güvenli bağlantısı için şarttır).
2. **Donanım (Kamera):** 
   * A2 Model 1080P WiFi IP Kamera (RTSP ve ONVIF protokolleri aktif olmalı).
   * Kameranın yerel ağdaki sabit IP adresi (Örn: `192.168.1.50`) ve RTSP portu (Varsayılan `554`).
3. **Geliştirme Ortamı (Mobil Uygulamayı Derlemek İçin):**
   * Flutter SDK (3.x ve üzeri)
   * Android Studio / VS Code
   * **Önemli Java Notu:** Android tarafında `Unsupported class file major version 69` gibi Gradle derleme hataları almamak için sistemde **JDK 17** veya **JDK 21** kullanılmalıdır (Java 25 yerine).

---

## 3. Adım Adım Sunucu (VPS) Kurulumu

Mobil uygulama tek başına görüntü üretemez; kameradan gelen RTSP akışını karşılayıp WebRTC'ye çevirecek sunucu katmanını VPS üzerinde ayağa kaldırman gerekir.

### Adım 1: Sunucu Portlarını Açma (Firewall)
VPS sunucuna SSH ile bağlan ve gerekli portlara izin ver:
```bash
sudo ufw allow 22/tcp      # SSH
sudo ufw allow 80/tcp      # HTTP / SSL doğrulama
sudo ufw allow 443/tcp     # HTTPS / WSS Güvenli WebSocket
sudo ufw allow 554/tcp     # RTSP Kamera Akışı
sudo ufw allow 8554/tcp    # Alternatif RTSP
sudo ufw allow 8889/tcp    # WebRTC Akış Portu
sudo ufw allow 10000:20000/udp # WebRTC RTP Medya Portları
sudo ufw enable
```

### Adım 2: Medya Köprüsünün Kurulumu (MediaMTX)
Kameranın ham RTSP akışını alıp WebRTC formatına dönüştürecek medya sunucusunu kur:
```bash
wget https://github.com/bluenviron/mediamtx/releases/download/v1.9.3/mediamtx_v1.9.3_linux_amd64.tar.gz
tar -zxvf mediamtx_v1.9.3_linux_amd64.tar.gz
```
Açılan `mediamtx.yml` dosyasının en altına kendi kameranın RTSP yolunu ekle:
```yaml
paths:
  palacam_stream:
    source: rtsp://kullanici_adi:sifre@KAMERA_IP_ADRESI:554/live/ch0
    sourceOnDemand: yes
```
Ardından medya sunucusunu başlat:
```bash
./mediamtx
```

### Adım 3: Sinyalleşme ve WebSocket Sunucusu (Node.js & MediaSoup)
Flutter uygulamasındaki `webrtc_provider.dart` dosyasının gönderdiği `register`, `create-transport`, `consume`, `ptz-control`, `onvif-discover` ve `reboot-camera` komutlarını karşılayacak Node.js sunucusunu kur:
```bash
sudo apt update && sudo apt install -y nodejs npm build-essential python3-pip
mkdir palacam-server && cd palacam-server
npm init -y
npm install mediasoup ws
```
Sunucu scriptini (`server.js`) SSL sertifikalarınla (Let's Encrypt) eşleştirerek `wss://` üzerinden başlat.

---

## 4. Yapay Zeka (AI) Entegrasyonu Nasıl Yapılır?

Bu yazılımı devralacak kişi kendi yapay zeka modelini (nesne tanıma, yüz tanıma, plaka okuma vb.) hiçbir ek uygulamaya ihtiyaç duymadan doğrudan sisteme bağlayabilir:

1. **Görüntü Beslemesi (RTSP / WebRTC Kancası):** VPS üzerinde çalışan MediaMTX, gelen kamera akışını aynı anda `rtsp://localhost:8554/palacam_stream` adresinden yerel olarak sunar. Python ile yazılmış AI servisi (OpenCV / YOLO / FastAPI) doğrudan bu yerel adresten sıfır gecikmeyle kareleri okuyabilir.
2. **Alarm Tetikleme (Webhook -> Mobil Uygulama):** AI modeli kamerada bir insan veya hareket tespit ettiğinde, Node.js sinyalleşme sunucusuna şu JSON paketini iletmesi yeterlidir:
   ```json
   {
     "type": "motion-alert",
     "data": {
       "cameraId": "171000000",
       "message": "Depo bölgesinde hareket algılandı!"
     }
   }
   ```
   Mobil uygulama bu paketi anında yakalar ve kullanıcıya gerçek zamanlı alarm düşürür.

---

## 5. Mobil Uygulamayı (Flutter) Çalıştırma

Sunucu tarafı hazır olduktan sonra telefon uygulamasını derlemek için şu adımları izle:

1. Proje klasörüne gir ve paketleri indir:
   ```bash
   flutter pub get
   ```
2. `lib/config.dart` dosyasını aç ve kendi VPS sunucunun adresini yaz:
   ```dart
   class AppConfig {
     static const String serverUrl = "wss://senin-vps-domain-veya-ip-adresin:port";
   }
   ```
3. Eğer bilgisayarında Java sürüm hatası (`major version 69`) alırsan, Android Studio'nun kendi JDK 17/21 dizinini Flutter'a tanıt:
   ```bash
   flutter config --jdk-dir="C:\Program Files\Android\Android Studio\jbr"
   ```
4. Telefonunu bağla (veya emülatörü aç) ve uygulamayı başlat:
   ```bash
   flutter run
   ```

---

## 6. Uygulama İçi Yetki Matrisi Özeti

Ayarlar sekmesinden değiştirilebilen kullanıcı rolleri ve sistemdeki karşılıkları:

| Özellik / Yetki | Admin | Operatör | İzleyici (Viewer) |
| :--- | :---: | :---: | :---: |
| Canlı Yayın İzleme (Main/Sub) | Evet | Evet | Evet |
| Çoklu Ekran Grid Görünümü | Evet | Evet | Evet |
| PTZ Yön ve Zoom Kontrolü | Evet | Evet | Hayır |
| Çift Yönlü Ses (Mikrofon) | Evet | Evet | Hayır |
| Kamerayı Yeniden Başlatma (Reboot) | Evet | Evet | Hayır |
| Kamera Ekleme / Silme / ONVIF | Evet | Hayır | Hayır |
| Zamanlanmış Kayıt & Sistem Ayarları | Evet | Hayır | Hayır |

---

## 7. Sık Karşılaşılan Sorunlar ve Çözümleri

* **"Sunucuda aktif kamera yayını yok" hatası:** VPS üzerindeki MediaMTX servisinin kameranın RTSP adresine erişebildiğinden emin ol. Kamera ev ağındaysa modemden port yönlendirme (554) yapılmış olmalı veya kamera VPN ile VPS'e bağlı olmalıdır.
* **Siyah ekran / Görüntü gelmiyor:** VPS güvenlik duvarında (Firewall) WebRTC UDP portlarının açık olduğundan ve `lib/config.dart` içindeki adresin `wss://` ile başladığından emin ol.
* **PTZ veya Reboot butonları görünmüyor:** Ayarlar sekmesindeki "Kullanıcı Yetki Matrisi" kısmından rolünün `Admin` veya `Operatör` seçili olduğunu kontrol et.

YAV ZATEN HERSEYI CLAUDE YAPACAK SEN SADECE BU YAZILIMI BIZIM  EVE UYGUN HALE GETIR DE O HALLEDER COK KAFANA TAKMA SEVILIYORSUN BB ....
