# Практическая работа № 2 — вариант 1

Петинов Демид Андреевич, Бивт-24-АЭ-2.

В [отчёте](отчет.md) описана архитектура CDC → SCD Type 2 → Lakehouse, её ограничения и учебный пример. [Схема PNG](architecture.png) и [исходник draw.io](architecture.drawio).

Для запуска учебного примера необходим работающий Docker Engine.

```bash
docker compose up -d --wait
docker compose exec -T demo psql -X -v ON_ERROR_STOP=1 -U student -d history_demo -f /docker-entrypoint-initdb.d/02-check.sql
docker compose down
```
