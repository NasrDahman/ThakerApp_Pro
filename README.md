# ThakerApp Pro

نسخة مطورة من ThakerApp: تطبيق دراسة عربي يعمل محليًا أولًا، مع جدول أسبوعي، مهام يومية، إشعارات، ومساعد ذكاء اصطناعي عبر بوابة HTTPS مستقلة.

## ما تم تحسينه

- واجهة Material 3 حديثة ومتجاوبة مع RTL.
- شاشة رئيسية أوضح مع تقدم اليوم والمهام المؤجلة.
- جدول أسبوعي أسهل في التحرير والحفظ.
- مساعد AI بواجهة محادثة محسنة وحفظ محلي للمحادثة.
- لا توجد مفاتيح AI داخل APK.
- دعم بوابة AI أساسية + بوابة احتياطية.
- timeout وأخطاء شبكة مفهومة بدل رسائل HTTP خام.
- إزالة الاعتماد الإنتاجي على `allorigins.win` و`workers.dev`.
- بوابة Node.js مستقلة: تحقق من المدخلات، rate limiting، health endpoint، وtimeout للمزود.
- GitHub Actions ينشئ ملفات Android، يولّد Isar، يشغل التحليل والاختبارات، ويبني APK Release ويرفعه كـArtifact.

## معمارية AI الجديدة

```text
Thaker Pro
   |
   | HTTPS
   v
Gateway A (independent host)
   |
   v
AI Provider

If Gateway A fails:
Thaker Pro -> Gateway B (optional independent fallback)
```

التطبيق **لا** يتصل بـAI provider مباشرة، ولا يحتوي API key.

## إعداد بوابة AI

داخل `backend/` توجد بوابة جاهزة للنشر على Render أو أي Node.js host يدعم HTTPS.

المتغيرات المطلوبة على الخادم:

```text
AI_API_URL=https://YOUR_PROVIDER/v1/chat/completions
AI_API_KEY=YOUR_SECRET
AI_MODEL=YOUR_MODEL
```

اختياريًا:

```text
ALLOWED_ORIGINS=*
RATE_LIMIT_WINDOW_MS=60000
RATE_LIMIT_MAX=30
AI_TIMEOUT_MS=45000
PORT=10000
```

> لا تضع `AI_API_KEY` في GitHub أو داخل Flutter أو داخل ملف `.env` مرفوع للمستودع.

بعد نشر البوابة، يجب أن يكون لديها:

```text
GET  https://YOUR-GATEWAY/health
POST https://YOUR-GATEWAY/v1/ai/chat
```

وتعيد `POST` بالشكل:

```json
{"reply":"..."}
```

## بناء التطبيق

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --release \
  --dart-define=THAKER_AI_BASE_URL=https://YOUR-GATEWAY/v1/ai/chat \
  --dart-define=THAKER_AI_FALLBACK_URL=https://YOUR-BACKUP/v1/ai/chat
```

إذا لم تضبط `THAKER_AI_BASE_URL` سيظل التطبيق يعمل محليًا، لكن المساعد سيعرض أن بوابة AI غير مهيأة.

## GitHub Actions

Workflow موجود في `.github/workflows/build.yml` ويقوم تلقائيًا بـ:

1. إنشاء ملفات Android.
2. تثبيت الحزم.
3. توليد ملفات Isar.
4. تشغيل `flutter analyze`.
5. تشغيل الاختبارات.
6. بناء APK Release.
7. رفع APK كـArtifact باسم `thaker-pro-release`.

لتمرير روابط البوابات إلى APK من GitHub Actions أضف Secrets:

```text
THAKER_AI_BASE_URL
THAKER_AI_FALLBACK_URL
```

القيمة هي رابط endpoint الكامل، مثل:

```text
https://your-gateway.example/v1/ai/chat
```

## رفع المشروع من Termux

بعد إنشاء repository فارغ باسم `ThakerApp_Pro`:

```bash
cd ~/Download/ThakerApp_Pro

git init
git branch -M main
git add .
git commit -m "feat: launch ThakerApp Pro"
git remote add origin https://github.com/NasrDahman/ThakerApp_Pro.git
git push -u origin main
```

استخدم GitHub credential/PAT أو الطريقة التي توفرها لك GitHub، ولا تضع المفتاح داخل ملفات المشروع.

## ملاحظة مهمة عن مشكلة VPN

الإصدار القديم كان يمر عبر:

```text
Flutter -> allorigins.win -> workers.dev -> AI
```

هذا يضيف اعتمادًا على نطاقين عامين يمكن أن يتأثرا بـDNS أو filtering أو routing في شبكة المستخدم.

الإصدار Pro يستخدم:

```text
Flutter -> HTTPS Gateway مستقل -> AI Provider
```

ويمكن تشغيل Gateway A وGateway B على مزودين مختلفين. لا يمكن ضمان الوصول من كل شبكة قبل اختبار رابط البوابة النهائي من شبكة الهاتف نفسها؛ لذلك لا يوجد في الكود أي ادعاء بأن مسارًا معينًا “يتجاوز الحجب” دون اختبار فعلي.
