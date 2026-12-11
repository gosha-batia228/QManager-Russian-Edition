# QManager Russian Edition для Quectel RM520N-GL

<div align="center">
  <img src="public/qmanager-mark.svg" alt="Логотип QManager" width="120" />
  <h3>Современный веб-интерфейс управления модемами Quectel</h3>
  <p>Мониторинг, настройка и оптимизация мобильного подключения на русском языке</p>

  ![Версия](https://img.shields.io/badge/версия-v0.1.19--eu.6--ru.1-blue?style=flat-square)
  ![Лицензия](https://img.shields.io/badge/license-MIT%20%2B%20Commons%20Clause-green?style=flat-square)
  ![Платформа](https://img.shields.io/badge/платформа-RM520N--GL-orange?style=flat-square)
  ![Next.js](https://img.shields.io/badge/Next.js-16-black?style=flat-square)
  ![React](https://img.shields.io/badge/React-19-61DAFB?style=flat-square)
</div>

Неофициальный некоммерческий форк [QManager Extended](https://github.com/nitanasgauseda/QManager-RM520N-extended), основанный на версии v0.1.19-eu.6. Оригинальный проект — [QManager RM520N](https://github.com/dr-dolomite/QManager-RM520N) автора DrDolomite. Авторство и лицензия сохранены.

## Что нового в Russian Edition

- Русский язык встроен в приложение и используется по умолчанию, если пользователь не выбрал другой язык.
- Единое поле AT-терминала для одиночных команд и списков команд. Последовательное выполнение, продолжение после обычных ошибок, остановка очереди и счётчик выполнения.
- Копирование истории AT-команд в буфер обмена с уведомлением.
- Дополнительная русификация системного журнала, последних событий на главной странице и журнала активности.
- Понятный статус шлюза LAN в режиме проброса IP: «Не используется».
- Собственный репозиторий обновлений.

**[Скачать первый тестовый релиз](https://github.com/gosha-batia228/QManager-Russian-Edition/releases/tag/v0.1.19-eu.6-ru.1).** Автоматическая сборка и проверка контрольной суммы прошли успешно; испытания именно этой сборки на реальном модеме ещё необходимы. Перед установкой сохраните настройки и обеспечьте резервный доступ к устройству.

Расширенная редакция также включает уведомления и команды Telegram, карту базовых станций, Cell Guard, защиту DNS, профили eSIM, проверку безопасности и другие функции. История изменений Extended Edition: [CHANGELOG-EU.md](CHANGELOG-EU.md) (на английском).

## Скриншоты

Иллюстрации интерфейса из исходного проекта; на них может отображаться английская локализация.

<div align="center">
  <img src="docs/screenshots/dashboard-overview.png" alt="Главная страница: состояние сети и сведения об устройстве" width="900" />
  <img src="docs/screenshots/dashboard-activity.png" alt="Агрегация частот, показатели устройства, задержка и последние события" width="900" />
  <img src="docs/screenshots/cellular-radio-info.png" alt="Информация о мобильной сети и радиомодуле" width="900" />
  <img src="docs/screenshots/about-device.png" alt="Сведения об устройстве" width="900" />
</div>

## Совместимость

QManager — преемник [SimpleAdmin](https://github.com/dr-dolomite/simpleadmin-mockup), заново разработанный на современном технологическом стеке.

Основная платформа — **Quectel RM520N-GL**, внутренняя ОС Linux (Qualcomm SDXLEMUR, ARMv7l, ядро 5.4.210). Возможна работа на других модемах Quectel со схожей архитектурой, включая SDX55 / SDXPRAIRIE. RG501Q-EU поддерживается сообществом, но не проверен сопровождающими проекта; совместимость не гарантируется.

## Возможности

### Сигнал и мониторинг сети

- Показатели RSRP, RSRQ, SINR в реальном времени, данные по каждой антенне (4×4 MIMO), графики за 30 минут.
- Статистика четырёх антенных портов и индикаторы качества сигнала.
- Настройка антенны: сравнение трёх положений по совокупной оценке сигнала.
- Обнаружение смены диапазонов, сот, агрегации и состояния подключения.
- Мониторинг задержки: история за 24 часа, джиттер, потери пакетов, часовые, 12-часовые и суточные сводки.
- Проверка доступности сети по HTTP/HTTPS с резервным адресом, обнаружением captive portal и настройкой чувствительности.
- Текущая скорость и накопленная статистика трафика.

### Настройка мобильной сети

- Фиксация диапазонов LTE/NR, базовых станций по PCI и точных частот по EARFCN/ARFCN; автоматическое резервирование диапазонов и сот, расписания смены сот.
- Создание, редактирование и удаление APN с шаблонами операторов.
- Профили SIM (APN, TTL/HL, необязательный IMEI) с автоматическим применением при смене SIM.
- Сохранение и восстановление сценариев подключения.
- Приоритеты типов сетей и режимов выбора.
- Сканирование обслуживающей и соседних сот, сравнение сигнала.
- Калькулятор частот по EARFCN/ARFCN.
- Отправка и приём SMS.
- Чтение, резервирование и изменение IMEI, генератор и проверка по алгоритму Луна, шаблоны TAC и поиск через imei.info.
- Управление списком запрещённых сетей FPLMN и выбор конфигурации MBN.

### Локальная сеть

- Настройка IPv4 TTL и IPv6 Hop Limit через iptables.
- Динамическая настройка MTU интерфейсов rmnet.
- Проброс IP на подключённое устройство.

### VPN и удалённый доступ

- Установка и управление Tailscale из интерфейса: список узлов, предупреждения, автозапуск, переключатель Tailscale SSH с учётом ACL.
- Встроенный межсетевой экран ограничивает доступ к веб-интерфейсу (80/443) доверенными интерфейсами и учитывает Tailscale; включён по умолчанию.

Переключатель Tailscale SSH применяется при каждом переподключении, в том числе после `tailscale up --reset`. Изменения через CLI или перенесённые из SimpleAdmin могут не отображаться в интерфейсе. Для синхронизации выключите и снова включите переключатель.

### Надёжность и оповещения

- Сторожевой таймер с четырьмя ступенями восстановления: перерегистрация AT+COPS, переключение CFUN, смена SIM и перезагрузка с ограничением частоты попыток.
- Уведомления о простоях по электронной почте (Gmail SMTP / msmtp) после восстановления.
- SMS-оповещения через QMI WMS (`qsms`) даже при недоступности передачи данных; повторные попытки, подавление дублей и кратковременных сбоев.
- Энергосбережение по расписанию через CFUN и cron.
- Встроенные OTA-обновления с проверкой и откатом.
- Системный журнал с поиском.

### Интерфейс

- Светлая и тёмная темы на базе OKLCH.
- Адаптивная вёрстка для компьютеров и планшетов.
- Авторизация через cookie с ограничением частоты запросов.
- Веб-консоль ttyd с полноэкранным режимом и состоянием подключения.
- AT-терминал с выполнением списка команд.
- Мастер первоначальной настройки.

## Установка

### Требования

- Quectel RM520N-GL с Ethernet RGMII.
- Доступ к модему по SSH или ADB.
- Entware в `/opt` (при отсутствии установщик попробует развернуть его автоматически; нужен интернет).

SimpleAdmin и RGMII Toolkit предварительно устанавливать не требуется.

### Через SSH или ADB

Выполните на самом модеме:

```sh
curl -fsSL -o /tmp/qmanager-installer.sh \
  https://raw.githubusercontent.com/gosha-batia228/QManager-Russian-Edition/5c047f4766db1c99439086008959dcc1e690233e/qmanager-installer.sh && \
  QMANAGER_VERSION=v0.1.19-eu.6-ru.1 bash /tmp/qmanager-installer.sh
```

Установщик скачивает релиз, проверяет SHA-256, подготавливает Entware и lighttpd, устанавливает интерфейс и серверную часть, настраивает службы systemd и при необходимости SSH (dropbear). Зависимости устанавливаются автоматически. При первичной настройке пароль SSH root синхронизируется с паролем веб-интерфейса. После установки модем перезагрузится.

Если `curl` отсутствует, но Entware уже установлен:

```sh
opkg update && opkg install curl
/opt/bin/curl -fsSL -o /tmp/qmanager-installer.sh \
  https://raw.githubusercontent.com/gosha-batia228/QManager-Russian-Edition/5c047f4766db1c99439086008959dcc1e690233e/qmanager-installer.sh && \
  QMANAGER_VERSION=v0.1.19-eu.6-ru.1 bash /tmp/qmanager-installer.sh
```

Альтернативно используйте `wget`:

```sh
wget -O /tmp/qmanager-installer.sh \
  https://raw.githubusercontent.com/gosha-batia228/QManager-Russian-Edition/5c047f4766db1c99439086008959dcc1e690233e/qmanager-installer.sh && \
  QMANAGER_VERSION=v0.1.19-eu.6-ru.1 bash /tmp/qmanager-installer.sh
```

Если загрузка на модеме невозможна, скачайте установщик на компьютер и передайте его через ADB. Пример для Windows PowerShell:

```powershell
curl.exe -fsSL -o qmanager-installer.sh https://raw.githubusercontent.com/gosha-batia228/QManager-Russian-Edition/5c047f4766db1c99439086008959dcc1e690233e/qmanager-installer.sh
adb push .\qmanager-installer.sh /tmp/
adb shell "QMANAGER_VERSION=v0.1.19-eu.6-ru.1 bash /tmp/qmanager-installer.sh"
```

Установщик создаёт ссылку `/usr/bin/curl` для последующих обновлений.

### Обновление

В Russian Edition предусмотрено обновление через **Система → Обновление ПО**. Загрузка, проверка и установка выполняются через интерфейс; предусмотрен откат. Переход с другого форка через его штатное OTA не гарантирован: его источник обновлений может отличаться.

### Удаление

```sh
# Обычное удаление
bash /tmp/qmanager_install/uninstall_rm520n.sh
# Без подтверждения
bash /tmp/qmanager_install/uninstall_rm520n.sh --force
# Без автоматической перезагрузки
bash /tmp/qmanager_install/uninstall_rm520n.sh --no-reboot
# С удалением настроек, профилей, паролей и Tailscale
bash /tmp/qmanager_install/uninstall_rm520n.sh --purge
```

Entware в `/opt/` сохраняется даже при полном удалении.

### Сброс пароля

Если забыли пароль веб-интерфейса, подключитесь по SSH от root:

```sh
qmanager_reset_password
```

Команда удаляет сохранённый хеш пароля и текущую сессию. Откройте веб-интерфейс и задайте новый пароль.

## Зависимости

- В комплекте: Rust-брокер AT/SMS `qmanager_atd` (ARMv7), ссылки `qcmd` и `qsms`, `jq`, `dropbear`.
- При установке загружается Ookla Speedtest CLI для ARMv7 armhf.
- Из Entware устанавливаются lighttpd, lighttpd-mod-openssl, sudo и при необходимости coreutils-timeout для старых BusyBox.
- Дополнительно через интерфейс можно установить msmtp.

## Технологии и архитектура

| Уровень | Технологии |
|---|---|
| Веб-интерфейс | Next.js 16, React 19, TypeScript 5 |
| Оформление | Tailwind CSS v4, OKLCH, Rethink Sans, JetBrains Mono |
| Компоненты | shadcn/ui, Recharts, React Hook Form, Zod |
| Серверная часть | Bash, CGI через lighttpd |
| AT и SMS | qcmd / qsms, Rust-брокер qmanager_atd |
| Службы | systemd |
| Пакеты | Bun при разработке, Entware opkg на модеме |

```text
Браузер → authFetch() → lighttpd → CGI → qcmd → qmanager_atd → /dev/smd11 → модем
                              ↕
                  /tmp/qmanager_status.json
                              ↑
                      qmanager_poller
```

Статический интерфейс Next.js размещается в `/usrdata/qmanager/www`. Сбор данных выполняют службы systemd. CGI читает кэш и выполняет AT-запросы; React-хуки управляют обновлением данных и состоянием интерфейса. Опрос адаптируется к активности браузера, обычно занимает около 3,7–4 секунд за цикл. QMI через QRTR дополнительно получает данные LTE; SMS использует QMI WMS без блокировки AT.

Документация: [адаптивный опрос](docs/reference/adaptive-polling.md), [QMI](docs/reference/qmi-lane.md), [SMS](docs/reference/sms.md).

Корневая файловая система модема по умолчанию доступна только для чтения; постоянные данные хранятся в `/usrdata/`, настройки — в `/etc/qmanager/`.

## Разработка

Требуется [Bun](https://bun.sh/) (рекомендуется) или Node.js 18+.

```sh
git clone -b eu-edition https://github.com/gosha-batia228/QManager-Russian-Edition.git
cd QManager-Russian-Edition
bun install
bun run dev
```

Откройте [http://localhost:3000](http://localhost:3000). Сервер разработки проксирует API на модем 192.168.225.1.

```sh
# Проверка локализации
bun run i18n:check
# Сборка статического интерфейса
bun run build
# Проверка типов
bunx tsc --noEmit
# Установочный архив и SHA-256
bun run package
```

## Структура проекта

```text
app/                         — страницы Next.js
components/                  — компоненты React
hooks/                       — хуки React
types/                       — типы TypeScript
lib/                         — вспомогательные функции
constants/                   — справочники и константы
public/locales/ru/           — встроенная русская локализация
scripts/                     — серверные сценарии
  etc/systemd/system/         — службы systemd
  etc/sudoers.d/              — правила полномочий CGI
  etc/qmanager/               — настройки по умолчанию
  usr/bin/                    — утилиты и фоновые процессы
  usr/lib/qmanager/           — общие библиотеки
  www/cgi-bin/quecmanager/    — CGI API
dependencies/                — ARM-бинарники и пакеты
docs/                        — документация
build.sh                     — сборка архива и контрольной суммы
```

## Серверные службы

| Служба | Назначение |
|---|---|
| qmanager-atd | Брокер AT/SMS/QMI, работа с /dev/smd11 |
| qmanager-auto-update | Автоматическая проверка обновлений |
| qmanager-cfun-fix | Восстановление радио при загрузке |
| qmanager-console | Веб-консоль ttyd |
| qmanager-discord | Необязательный бот Discord |
| qmanager-dpi | Управление трафиком (tpws) |
| qmanager-dpi-ensure | Восстановление правила перенаправления трафика |
| qmanager-ethernet | Применение скорости Ethernet |
| qmanager-firewall | Защита портов 80/443 |
| qmanager-firewall-watch | Поддержание правил IPv6 |
| qmanager-imei-check | Проверка резервной копии IMEI |
| qmanager-mtu | Настройка MTU |
| qmanager-ping | Мониторинг задержки |
| qmanager-poller | Опрос модема, кэш и события |
| qmanager-scenario-schedule | Сценарии подключения по расписанию |
| qmanager-scheduled-reboot | Перезагрузки по расписанию |
| qmanager-setup | Подготовка каталогов и настроек |
| qmanager-sites | Мониторинг сайтов |
| qmanager-sms-forward | Пересылка SMS |
| qmanager-sms-storage | Восстановление маршрутизации SMS |
| qmanager-tower-failover | Восстановление фиксации соты |
| qmanager-tower-schedule-apply | Применение фиксации по расписанию |
| qmanager-tower-schedule-clear | Сброс фиксации по расписанию |
| qmanager-ttl | Применение TTL/HL |
| qmanager-watchcat | Сторожевой таймер подключения |

## Авторы и поддержка

- [DrDolomite](https://github.com/dr-dolomite) — оригинальный QManager.
- [nitanasgauseda](https://github.com/nitanasgauseda/QManager-RM520N-extended) — Extended Edition.
- [gosha-batia228](https://github.com/gosha-batia228) — Russian Edition.

Спасибо авторам оригинального проекта и участникам сообщества переводчиков.

Поддержать разработчика оригинального QManager можно через [Wise](https://wise.com/pay/business/blackcatdev?currency=USD), [PayPal](https://paypal.me/iamrusss) или [GitHub Sponsors](https://github.com/sponsors/dr-dolomite).

## Логотип

Кольцо символизирует сеть, а луч — передачу сигнала из устройства. Вместе они образуют букву Q (QManager и Quectel). Логотип построен на сетке 48×48; луч закреплён в центре кольца. Два исходных оттенка системы оформления: `oklch(0.623 0.214 259.815)` и `oklch(0.488 0.243 264.376)`. Подробнее: [DESIGN.md](DESIGN.md).

## Лицензия

Проект распространяется по [MIT License с Commons Clause](LICENSE). Разрешено использовать, модифицировать, создавать форки и распространять проект для личных и некоммерческих целей. Продажа проекта, включая форки, и предоставление его в составе коммерческих продуктов или платных услуг ограничены условиями лицензии. За коммерческой лицензией обращайтесь к [DrDolomite](https://github.com/dr-dolomite). Юридически значимым остаётся оригинальный текст лицензии.

## Обратная связь

Если обнаружили ошибку, неточный перевод или хотите предложить улучшение, создайте [обращение в репозитории](https://github.com/gosha-batia228/QManager-Russian-Edition/issues). Укажите модель модема, версию прошивки и QManager, описание проблемы и шаги для её воспроизведения.
