# 📱 2FA (İki Faktörlü Kimlik Doğrulama) Uygulaması

Bu proje, Flutter kullanarak geliştirdiğim bir iki faktörlü kimlik doğrulama (2FA) uygulamasıdır. Uygulamanın amacı, kullanıcıların hesaplarına ekstra güvenlik katmanı eklemelerine yardımcı olmaktır. Google Authenticator mantığıyla çalışmaktadır.

## 🔐 Giriş ve Kayıt İşlemleri

Uygulamanın giriş ekranında kullanıcıya üç farklı seçenek sunulmaktadır:

- 📧 E-posta ve şifre ile giriş/kayıt
- 📲 Telefon numarası ile giriş
- 🔐 Google hesabı ile giriş

Firebase Authentication servisi ile tüm giriş işlemleri güvenli şekilde yapılmaktadır.

## 🏠 Ana Ekran

Kullanıcı giriş yaptıktan sonra karşısına ana ekran gelmektedir. Bu ekran üzerinde:

- ➕ “2FA Kodu Ekle” butonu ile yeni bir hesap eklenebilir. Kullanıcı isterse *secret key* ile manuel giriş yapabilir ya da QR kod tarayarak otomatik ekleme yapabilir.
- Eklenen her hesap için 6 haneli bir kod gösterilir. Bu kod her **30 saniyede bir otomatik olarak değişmektedir**.
- Kodun yanında, eklenen hesabın adı gibi bilgiler görüntülenir.
- Kodların altında iki buton yer alır:
    - 📋 Kopyalama
    - 🗑️ Silmeg 
- Kodun etrafındaki halka şeklindeki zaman göstergesi, kalan süreye göre renk değiştirir:
    - 0–10 saniye: Mavi
    - 10–20 saniye: Sarı
    - 20–30 saniye: Kırmızı

## 👤 Profil ve Menü

Ana ekranın sol üst köşesinde bulunan menü ikonu ile profil ekranına ulaşılabilir. Bu bölümde:

- ✅ E-posta doğrulama işlemi yapılabilir.
- 🔒 Kullanıcı şifresini değiştirebilir.
- 🚪 Çıkış yap seçeneği ile uygulamadan çıkış yapılabilir.

## 🧩 Kullanılan Teknolojiler

- Flutter
- Firebase (Auth, Firestore)
- Google Sign-In
- QR Code Scanner
- TOTP algoritması (time-based one-time password)

## ⚙️ Kurulum

Projeyi çalıştırmak için aşağıdaki adımlar izlenebilir:

```bash
git clone https://gitlab.com/kullaniciadi/2fa_flutter_app.git
cd 2fa_flutter_app
flutter pub get
flutter run
