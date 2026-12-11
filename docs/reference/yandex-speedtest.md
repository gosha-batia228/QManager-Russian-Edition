# Yandex Internetometer (Russian Edition)

Unofficial HTTPS measurement engine adapted from [Sergey Lopukhov's MIT project](https://github.com/sergeylopukhov/luci-app-yandex-internetometer), source commit 7996aaedfd0bd99daed30ad2375dcdd3d01e3936. License installed with the backend. No LuCI/UCI, no native HTTP engine, no notifications, no scheduled tests. Temporary results and history are kept in /tmp. The server API is unofficial and may change; failures must not affect connectivity. Tests run on the modem, not the browser.

Ookla is optional and its proprietary archive is not redistributed. For offline installation, obtain the official ARMHF 1.2.0 tarball on a PC, transfer it to /usrdata/root/bin/ookla-speedtest-1.2.0-linux-armhf.tgz as root, then rerun the installer. The pinned SHA-256 is checked before extraction. No modem-side download is needed if the archive matches. Otherwise the installer attempts the original official URL and continues on failure.

## Русский

Яндекс — основной вариант в диалоге тестирования. Ookla остаётся отдельной вкладкой. Для автономной установки Ookla загрузите оригинальный архив на ПК, затем перенесите его на модем и повторите установку. Сетевые настройки и IP Passthrough не меняются.
