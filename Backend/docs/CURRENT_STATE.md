# الحالة الحالية — Gaming Center Backend

**التاريخ:** 2026-12-03  
**الإطار:** ASP.NET Core + EF Core + Identity + PostgreSQL (`net10.0`)  
**الأسلوب:** 4-Layer Layered Architecture (وفق `ARCHITECTURE_TRANSFER_BLUEPRINT.md`)

## ما تم إنجازه

| الطبقة | الحالة |
|---|---|
| Domain (Auth + Audit + Attachment + Gaming entities) | مكتمل |
| Application (Services, DTOs, Validators عربية, Gates, Result) | مكتمل |
| Infrastructure (DbContext, Repos, UoW, Identity, JWT, Seed, Migration) | مكتمل |
| API (Program, Middleware, Controllers, ApiResponse, AuthorizePermission) | مكتمل |
| Application.Tests (CenterScopeGate + Validators) | مكتمل |
| API / Infrastructure IntegrationTests | هيكل + smoke أساسي |

## Schemas

- `public`: Identity / Permissions / RefreshTokens / Sessions / AuditLog / Attachments
- `gaming`: Center, Device, GamingSession, Sale, SaleItem, Purchase, OperationalExpense

## غير مكتمل / لاحقًا

- حماية DB triggers لمنع UPDATE/DELETE على AuditLog
- فحص magic bytes كامل للمرفقات (النمط موجود ككيان؛ خدمة الملفات غير مكتملة)
- اختبارات Integration ضد PostgreSQL حقيقي (Testcontainers)
- Progressive lockout كامل + dummy hash timing على فشل الدخول
- توثيق OpenAPI مفصّل لكل عقد FR

## أوامر التحقق

```bash
dotnet build Backend.sln
dotnet test Application.Tests
dotnet ef database update -p Infrastructure -s API
dotnet run --project API
```
