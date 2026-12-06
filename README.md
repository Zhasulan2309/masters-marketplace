# Маркетплейс мастеров

Мобильное приложение (клиенты и мастера), админка и бэк. Рынок: Казахстан, языки ru/kk.

```
.
├── api/openapi.yaml        контракт API (источник правды для всех трёх частей)
├── backend/                Java 17, Spring Boot 3, PostgreSQL, Flyway
│   └── src/main/resources/db/migration/V1__init.sql   схема БД
├── admin/                  React + TypeScript + Vite (админка и кабинет поставщика)
├── mobile/                 Flutter (клиент и мастер в одном приложении)
├── docker-compose.yml      Postgres, Redis, MinIO (+ создание бакетов)
└── .env.example
```

## Быстрый старт

1. Инфраструктура:
   ```
   docker compose up -d
   ```
   Postgres `localhost:5432`, MinIO API `:9000`, консоль MinIO http://localhost:9001 (`minioadmin` / `minioadmin`).

2. Бэк (нужна JDK 17):
   ```
   cd backend
   mvn spring-boot:run
   ```
   Проверка: http://localhost:8080/api/v1/ping, Swagger UI: http://localhost:8080/swagger-ui.html.
   Flyway сам применит `V1__init.sql` при первом запуске.

3. Админка:
   ```
   cd admin
   npm install
   npm run dev
   ```
   http://localhost:5173 (запросы `/api` проксируются на бэк).

4. Мобилка (нужен Flutter SDK, проверено на 3.50). Папки `android/` и `ios/` уже созданы:
   ```
   cd mobile
   flutter pub get
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
   ```
   `10.0.2.2` — localhost компьютера из Android-эмулятора. На реальном телефоне укажите IP компьютера в сети.
   Проверки: `flutter analyze` и `flutter test`. Анализатор показывает предупреждения `deprecated_member_use`:
   в этой версии Flutter `package:flutter/material.dart` помечен устаревшим в пользу `material_ui`. Код работает,
   миграцию сделаем отдельным шагом.

## Что уже есть

- **backend:** сборка, конфиг, JWT-сервис и фильтр, правила доступа по ролям (`/admin/**` только ADMIN, `/supplier/**` только SUPPLIER),
  единый формат ошибок, S3/MinIO (presigned URL), CORS для админки, пакеты модулей, тест JWT.
- **admin:** вход, защищённые маршруты, авто-обновление токена, сводка, модерация мастеров.
- **mobile:** ru/kk локализация, роутер с редиректом на вход, Dio с авто-refresh токена, экран входа по SMS, нижняя навигация.

## Чего ещё нет (следующие шаги по плану)

Готово на бэке: `/auth/*` (SMS-код, email+пароль, refresh с ротацией, logout), `GET` и `PATCH /me`
(имя, email, язык) и сидер первого админа.
Не реализовано: `/me/devices`, `/me/addresses`, `/files/*`, заявки, отклики, чат, магазин, платежи,
реальный SMS-провайдер (сейчас код пишется в лог, `app.sms.provider=log`).
Для локального входа без чтения лога можно задать `OTP_FIXED_CODE=123456` (только dev!).

**Первый админ:** задайте `ADMIN_EMAIL` и `ADMIN_PASSWORD` (от 12 символов) перед запуском бэка, например:
```
$env:ADMIN_EMAIL="admin@example.com"; $env:ADMIN_PASSWORD="длинный-пароль-12+"; mvn spring-boot:run
```
Аккаунт создастся при старте, повторные запуски ничего не меняют. Если пользователь с таким email уже есть,
ему добавится роль ADMIN, пароль останется прежним. После первого входа уберите `ADMIN_PASSWORD` из окружения.

Тесты бэка (`mvn test`) поднимают встроенный PostgreSQL без Docker и применяют боевую миграцию.
