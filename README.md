# MediTrack

Flutter ile geliştirilmiş ilaç hatırlatma ve doktor randevusu takip uygulaması.

## Özellikler

- SQLite ile kalıcı ilaç ve randevu kayıtları
- İlaç ekleme, düzenleme, silme, arama ve filtreleme
- Takvimde günlük ilaç programı ve kullanım durumu
- Android yerel bildirimleri
- Provider durum yönetimi
- Örnek ilaç kataloğu API entegrasyonu
- Açık/koyu tema ve kullanıcı tercihleri

## Çalıştırma

```bash
flutter pub get
flutter run
```

## Kalite Kontrolleri

```bash
flutter analyze
flutter test
flutter build apk --debug
```

Android derlemesi için Flutter SDK yanında Android SDK'nın kurulmuş ve `ANDROID_HOME` ortam değişkeninin tanımlı olması gerekir.
