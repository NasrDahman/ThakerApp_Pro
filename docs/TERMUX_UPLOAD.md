# رفع ThakerApp Pro من Termux

بعد فك الضغط في `Download`:

```bash
cd ~/Download/ThakerApp_Pro

git init
git branch -M main
git add .
git commit -m "feat: launch ThakerApp Pro"
git remote add origin https://github.com/NasrDahman/ThakerApp_Pro.git
git push -u origin main
```

إذا كان GitHub يطلب تسجيل دخول، استخدم GitHub CLI أو PAT/credential بالطريقة التي تفضلها. لا تضع PAT داخل الملفات أو commit history.

بعد نجاح push، افتح تبويب **Actions** في repository وانتظر:

- Analyze
- Test
- Build release APK

ثم من نتيجة workflow نزّل Artifact:

`thaker-pro-release`

### أسرار GitHub المطلوبة للـAPK

في Settings → Secrets and variables → Actions أضف:

- `THAKER_AI_BASE_URL`
- `THAKER_AI_FALLBACK_URL` (اختياري)

هذه ليست مفاتيح مزود AI؛ إنها فقط روابط بوابات HTTPS.
