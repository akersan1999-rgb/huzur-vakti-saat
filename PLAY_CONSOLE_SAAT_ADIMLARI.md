# Huzur Vakti Saat (Wear OS) — Google Play Console Yayınlama Adımları

Telefon uygulamasındaki **"Saate Kur"** düğmesi artık AndroidX `RemoteActivityHelper` kullanarak eşli Wear OS saatinde doğrudan Google Play Store sayfasını (`market://details?id=com.ersanak.huzurvakti.wear`) açar.

## 1. Play Console'da Wear OS Form Faktörünü Açma
1. Google Play Console'da **Huzur Vakti** uygulamasını aç.
2. Sol menüden **Test et ve yayınla → Kurulum → Gelişmiş ayarlar → Form faktörleri** bölümüne gir.
3. **+ Form faktörü ekle → Wear OS** seçeneğini ekle.
4. Wear OS yayın parçası için `huzur-vakti-saat` deposundan alınan imzalı **AAB** dosyasını (`com.ersanak.huzurvakti.wear` veya aynı paket adıyla ayrı sürüm kodu) yükle.

## 2. Zorunlu Wear OS Mağaza Varlıkları
- En az **1 adet 1:1 kare (minimum 384×384 px)** yuvarlak çerçevesiz saat ekran görüntüsü yükle.
- **Bağımsız Uygulama (Standalone):** `AndroidManifest.xml` içindeki `com.google.android.wearable.standalone` meta verisinin `true` olduğunu doğrula.
- **Hedef Mimari:** Galaxy Watch 4/5/6/7/8 uyumu için hem `armeabi-v7a` hem `arm64-v8a` içeren AAB (`flutter build appbundle --release`) yükle.

## 3. Telefon ↔ Saat Veri Senkronizasyonu (Data Layer)
- Telefon uygulamasındaki `MainActivity.kt` vakitleri `/huzur_vakti/vakitler` Data Layer yoluna yazar.
- Saat uygulaması aynı imzalama anahtarıyla (release keystore) imzalandığında Google Play Services Wearable Data Layer otomatik olarak eşleşir ve telefonla birebir aynı vakit kaynağını gösterir.
