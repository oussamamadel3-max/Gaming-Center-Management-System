# Gaming Center Management System — Backend

ASP.NET Core Web API (`net10.0`) لنظام إدارة مراكز الألعاب، مبني وفق **4-Layer Layered Architecture** المنقولة من `ARCHITECTURE_TRANSFER_BLUEPRINT.md`.

## الهيكل

```text
Backend.sln
├── Domain
├── Application
├── Infrastructure
├── API
├── Application.Tests
├── API.IntegrationTests
└── Infrastructure.IntegrationTests
```

اتجاه الاعتمادات: `API → Infrastructure → Application → Domain`

## المتطلبات

- .NET SDK 10.0.401+
- PostgreSQL 15+ (أو Docker)

## التشغيل

1. عدّل سلسلة الاتصال في `API/appsettings.json` أو أنشئ `API/appsettings.Local.json`.
2. طبّق الهجرات:

```bash
dotnet ef database update -p Infrastructure -s API
```

3. شغّل الـ API:

```bash
dotnet run --project API
```

- Swagger (Development): `/swagger`
- Health: `/health`

### حساب مزود الخدمة (Seed)

| الحقل | القيمة |
|---|---|
| Username | `provider` |
| Password | `ChangeMe!Provider1` |

استخدم `POST /api/centers/provision` لإنشاء مركز + مالك جديد (صلاحية مزود الخدمة).

## الوحدات المنفّذة

- المصادقة (JWT 15 دقيقة / Refresh 30 يومًا) + جلسات + صلاحيات
- تهيئة المراكز (Service Provider)
- الأجهزة / جلسات اللعب / المبيعات / المشتريات / المصاريف
- التقارير ولوحة التحكم
- عزل المستأجر عبر `CenterId` من JWT (`CenterScopeGate`)

## البناء والاختبار

```bash
dotnet build Backend.sln
dotnet test Application.Tests
```
