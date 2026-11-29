# Практическая работа № 2 — вариант 1

Петинов Демид Андреевич, Бивт-24-АЭ-2.

В [отчёте](отчет.md) описана архитектура CDC → SCD Type 2 → Lakehouse, её ограничения и учебный пример. [Схема PNG](architecture.png) и [исходник draw.io](architecture.drawio).

Для запуска CDC-стенда на Linux или в Git Bash с работающим Docker Engine:

```bash
bash cdc/check.sh
docker compose logs consumer
docker compose down
```

Скрипт ожидает снимок исходной строки, меняет владельца и статус и выводит историю. Конфигурация `cdc/config.json` учебная. Состояние автоматической проверки см. в разделе Actions.
