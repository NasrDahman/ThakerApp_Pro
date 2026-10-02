# نشر بوابة الذكاء الاصطناعي

## 1. نشر Gateway

يمكن نشر مجلد `backend/` كخدمة Node.js.

### Render

الملف `backend/render.yaml` جاهز كبداية. أنشئ Web Service/Blueprint من المستودع ثم ضع الأسرار في Environment Variables:

- `AI_API_URL`
- `AI_API_KEY`
- `AI_MODEL`

لا تحفظ `AI_API_KEY` في Git.

### التحقق

بعد النشر:

```bash
curl -fsS https://YOUR-GATEWAY/health
```

الاستجابة المتوقعة:

```json
{"ok":true,"configured":true}
```

ثم اختبر endpoint:

```bash
curl -X POST https://YOUR-GATEWAY/v1/ai/chat \
  -H 'Content-Type: application/json' \
  -d '{"prompt":"اشرح لي مفهوم OSI باختصار"}'
```

المتوقع:

```json
{"reply":"..."}
```

## 2. Gateway احتياطي

لتحقيق resilience حقيقي، انشر نسخة ثانية من `backend/` على مزود مختلف، ثم استخدم رابطها في:

```text
THAKER_AI_FALLBACK_URL
```

لا تجعل البوابتين تعتمدان على نفس DNS/CDN إذا كان الهدف مقاومة أعطال routing أو filtering.

## 3. فحص من الهاتف

من Termux على الهاتف، بدون VPN، اختبر:

```bash
curl -i https://YOUR-GATEWAY/health
```

ثم شغّل التطبيق بنفس رابط البوابة.

إذا فشل `/health` بدون VPN ونجح معه، فالمشكلة قبل الوصول إلى مزود AI نفسه: DNS/routing/filtering إلى البوابة. إذا نجح `/health` وفشل `/v1/ai/chat`، فافحص إعدادات مزود AI أو مفتاحه أو نموذج الخدمة.
