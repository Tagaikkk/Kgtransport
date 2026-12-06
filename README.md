# KG Transport — MVP

Транспортная платформа Кыргызстана: межгород, грузоперевозки (аукцион), спецтехника на карте.
Сейчас готово **ядро**: вход по OTP (+996), профиль и роли, гараж, верификация с модерацией.

```
apps/api        NestJS 11 + PostgreSQL 16/PostGIS + Redis (модульный монолит, Clean Architecture)
apps/mobile     Flutter (Android в приоритете), Riverpod 3, go_router, ru/ky
packages/api-contract/openapi.json   контракт API (генерируется из backend)
infra/docker-compose.yml             Postgres+PostGIS, Redis, MinIO (S3) для разработки
docs/schema.sql                      целевая схема БД всех модулей
```

## Запуск локально

```bash
# 1. Инфраструктура
docker compose -f infra/docker-compose.yml up -d

# 2. Backend
cd apps/api
cp .env.example .env            # секреты: openssl rand -base64 48
npm ci
npm run db:migrate
npm run admin:create -- --email admin@example.kg --role superadmin   # выведет пароль и otpauth:// для TOTP
npm run start:dev               # http://localhost:3000/api/v1, Swagger: http://localhost:3000/api/docs
```

В режиме `OTP_PROVIDER=console` код входа печатается в лог сервера. Фиксированные коды для QA и
ревью Google Play: `OTP_TEST_CODES=+996700000009:123123`.

```bash
# 3. Приложение (эмулятор Android ходит на хост через 10.0.2.2)
cd apps/mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

Для реального телефона в той же Wi-Fi сети укажите IP компьютера вместо `10.0.2.2`.
HTTP без TLS разрешён только в debug-сборке; release-сборка работает только по HTTPS.

## Веб-демо без сервера

Тот же код приложения, но вместо API — данные в памяти вкладки (`lib/demo/`): код входа `111111`,
документы «одобряются» через 15 секунд. Удобно показать заказчику или проверить вёрстку.

```bash
cd apps/mobile
flutter build web --release --dart-define=DEMO=true --no-web-resources-cdn
```

## Тесты

```bash
cd apps/api && npm test          # unit + e2e (нужны Postgres и Redis, БД kgt_test создаётся сама)
cd apps/mobile && flutter test   # unit + widget

# контракт мобильного клиента против запущенного API (с OTP_TEST_CODES=+996700000009:123123)
cd apps/mobile && flutter test test/contract --dart-define=CONTRACT_API_URL=http://127.0.0.1:3000/api/v1
```

## Соглашения

- Деньги — `BIGINT` в тыйынах; время — `timestamptz` (UTC); координаты — `geography(Point,4326)`.
- Миграции — только SQL (`apps/api/db/migrations/NNNN_*.sql`), применённые не редактируются.
- Ошибки API: `{code, message, details}`; `message` переведён по `Accept-Language` (ru/ky),
  логика клиента опирается только на `code`.
- Файлы грузятся напрямую в S3 по presigned POST; документы — в приватный бакет, на модерацию
  отдаются по подписанным ссылкам.
- Тексты на кыргызском (`apps/mobile/lib/l10n/app_ky.arb`, `apps/api/src/shared/i18n/messages.ts`,
  категории техники) — черновик, нужна вычитка носителем языка.
