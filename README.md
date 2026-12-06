# KG Transport — MVP

Транспортная платформа Кыргызстана в одном приложении:

| Раздел | Что умеет |
|---|---|
| **Межгород** | Водитель публикует рейс с остановками по сёлам и ценой места от начала маршрута; пассажир ищет по любому отрезку («Нарын → Бишкек» на рейсе Ат-Башы → Бишкек), бронирует места или отправляет посылку; водитель подтверждает/отклоняет, начинает и завершает рейс. Телефоны сторон открываются после подтверждения. |
| **Грузоперевозки** | Аукцион как в InDrive: заказчик называет цену, водители рядом отвечают «беру» или своей ценой со временем подачи; заказчик поднимает цену или выбирает водителя; дальше статусы «на месте → погрузка → в пути → доставлено». |
| **Спецтехника** | Карта кранов, экскаваторов, манипуляторов, самосвалов, эвакуаторов с фильтрами (грузоподъёмность, вылет стрелы, ковш, радиус выезда, «только свободные»); владелец одним нажатием ставит «Свободен / Занят / Не работает» и принимает заявки на часы или смены. |
| **Кошелёк** | Баланс в сомах (двойная запись), пополнение через Freedom Pay; допуск к работе в каждом разделе — **смена на 24 ч** или **комиссия с каждой сделки** при минимальном балансе. |
| **Общее** | Вход по OTP на +996 (WhatsApp, резерв — SMS), роли «Заказчик/Водитель» в одном аккаунте, гараж, проверка документов с модерацией, отзывы и рейтинг, уведомления, русский и кыргызский с первого экрана. |
| **Админ-панель** | Модерация документов и машин, пользователи и блокировки, тарифы (смена/комиссия по разделам), платежи и ручные корректировки баланса, вход по паролю + TOTP. |

**Веб-демо без сервера:** код входа `111111`; на экране водителя кнопка «Заполнить гараж» сразу даёт
одобренный профиль, минивэн, Портер и автокран, чтобы попробовать все разделы. Другие участники
(водители, пассажиры, владельцы техники) изображаются демо-событиями через несколько секунд.

## Структура

```
apps/api        NestJS 11 + PostgreSQL 16/PostGIS + Redis — модульный монолит (auth, users, garage,
                verification, geo, billing, intercity, cargo, special, reviews, notifications, admin)
apps/mobile     Flutter (Android в приоритете), Riverpod 3, go_router, flutter_map, ru/ky
apps/admin      Админ-панель: React 19 + Vite
packages/api-contract/openapi.json   контракт API (генерируется из backend)
infra/docker-compose.yml             Postgres+PostGIS, Redis, MinIO (S3) для разработки
docs/schema.sql                      схема БД
```

## Запуск локально

```bash
# 1. Инфраструктура
docker compose -f infra/docker-compose.yml up -d

# 2. Backend
cd apps/api
cp .env.example .env            # секреты: openssl rand -base64 48
npm ci
npm run db:migrate              # схема + справочники: категории техники, 54 населённых пункта, тарифы
npm run admin:create -- --email admin@example.kg --role superadmin   # выведет пароль и otpauth:// для TOTP
npm run start:dev               # http://localhost:3000/api/v1, Swagger: http://localhost:3000/api/docs

# 3. Админ-панель
cd apps/admin
npm ci
VITE_API_URL=http://localhost:3000/api/v1 npm run dev     # http://localhost:5173

# 4. Приложение (эмулятор Android ходит на хост через 10.0.2.2)
cd apps/mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api/v1
```

В режиме `OTP_PROVIDER=console` код входа печатается в лог сервера. Фиксированные коды для QA и
ревью Google Play: `OTP_TEST_CODES=+996700000009:123123`. Для телефона в той же Wi-Fi сети укажите
IP компьютера вместо `10.0.2.2`. HTTP без TLS разрешён только в debug-сборке.

### Настройки приложения (`--dart-define`)

| Переменная | Назначение |
|---|---|
| `API_BASE_URL` | адрес API |
| `MAP_TILES_URL` | шаблон тайлов карты `https://…/{z}/{x}/{y}.png`. По умолчанию OpenStreetMap — **только для разработки** (их политика запрещает нагрузку от приложений); в продакшене — ключ MapTiler, 2ГИС, Яндекс и т. п. Пустая строка — схематичная карта без интернета. |
| `DEMO=true` | веб-демо с данными в памяти вкладки (`lib/demo/`) |

### Платежи

- `PAYMENTS_TEST_PROVIDER=true` — тестовое пополнение проходит сразу (в production запрещено).
- **Freedom Pay (PayBox):** `FREEDOMPAY_MERCHANT_ID`, `FREEDOMPAY_SECRET_KEY` из кабинета мерчанта;
  `result_url` = `$PUBLIC_API_URL/api/v1/payments/freedompay/result`. Подпись запросов и колбэков
  проверяется, повторный колбэк не зачисляет деньги второй раз.
- **O!Деньги / O!Касса, MBank, Элсом** подключаются отдельным адаптером: реализуйте
  `PaymentProvider` (`apps/api/src/modules/billing/domain/payment-provider.ts`) и зарегистрируйте его
  в `billing.module.ts`; API начнёт отдавать его в списке способов оплаты, а название для экрана
  пополнения добавьте в `apps/mobile/lib/features/wallet/presentation/wallet_page.dart`.

Тарифы по умолчанию (меняются в админке): межгород — смена 200 сом или 5 % с подтверждённой брони;
грузы — 300 сом или 10 % с заказа; спецтехника — 500 сом или 200 сом с принятой заявки.

## Веб-демо

```bash
cd apps/mobile
flutter build web --release --dart-define=DEMO=true --no-web-resources-cdn
```

## Тесты

```bash
cd apps/api && npm test          # unit + e2e (нужны Postgres и Redis, БД kgt_test создаётся сама)
cd apps/mobile && flutter test   # unit + widget, включая сквозные сценарии трёх разделов на демо-рынке
cd apps/admin && npm run build   # проверка типов и сборка

# OpenAPI-контракт (нужен .env с Postgres и Redis)
cd apps/api && npm run openapi

# контракт мобильного клиента против запущенного API (с OTP_TEST_CODES=+996700000009:123123)
cd apps/mobile && flutter test test/contract --dart-define=CONTRACT_API_URL=http://127.0.0.1:3000/api/v1
```

## Соглашения

- Деньги — `BIGINT` в тыйынах (1 сом = 100); время — `timestamptz` (UTC); координаты — `geography(Point,4326)`.
- Миграции — только SQL (`apps/api/db/migrations/NNNN_*.sql`), применённые не редактируются.
- Ошибки API: `{code, message, details}`; `message` переведён по `Accept-Language` (ru/ky),
  логика клиента опирается только на `code` (например, `SHIFT_REQUIRED` открывает покупку смены).
- Файлы грузятся напрямую в S3 по presigned POST; документы — в приватный бакет, на модерацию
  отдаются по подписанным ссылкам.

## До запуска в продакшен

- SMS-шлюз для OTP (Nikita.kg, SMSPRO и т. п.): сейчас в live-режиме работает WhatsApp Cloud API,
  SMS подключается ещё одним `OtpTransport` в `apps/api/src/infrastructure/otp/`.
- Push-уведомления (FCM): уведомления уже пишутся в БД и показываются в приложении, отправку на
  телефон добавить к `NotificationsService`.
- Ключ тайлов карты (`MAP_TILES_URL`) и подпись release-сборки Android.
- Тексты на кыргызском (`apps/mobile/lib/l10n/app_ky.arb`, `apps/api/src/shared/i18n/messages.ts`,
  категории техники) — черновик, нужна вычитка носителем языка.
