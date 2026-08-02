# Сборка RNS-Gate

Этот проект создаёт загрузочный образ Buildroot для Orange Pi Zero. Результат любой успешной сборки — `outsideBuild/sdcard.img`; рядом создаётся файл проверки целостности `outsideBuild/sdcard.img.sha256`.

## Требования и ограничения

- Сборка требует x86_64 Linux, нескольких гигабайт свободного места и стабильного доступа к `buildroot.org` и исходникам пакетов.
- Используется зафиксированный выпуск Buildroot `2026.02.1`. Его архив, исходники и каталог `Firmware/system/output_gate` являются кэшем и не должны добавляться в Git.
- Первый запуск скачивает и собирает компилятор, ядро и все пакеты. Он может выполняться продолжительное время. Последующие сборки используют кэш.
- Образ предназначен для Orange Pi Zero. Не записывайте его на рабочий диск компьютера; используйте только съёмную microSD-карту, точно проверив имя устройства.
- Нативная сборка протестирована в среде с GCC 13 (Ubuntu 24.04). На Fedora с GCC 16.1.1 Buildroot 2026.02.1 не собирает свой host GCC 14.3.0 из-за несовместимости `char8_t`; на такой Fedora используйте контейнерный вариант ниже.

## Один сценарий сборки

Из корня репозитория запустите:

```bash
chmod +x Firmware/system/config.sh Firmware/system/build-image.sh
Firmware/system/build-image.sh
```

Сценарий при первом запуске скачивает и конфигурирует Buildroot, собирает систему, проверяет наличие созданного `sdcard.img`, копирует его в `outsideBuild/sdcard.img` и рассчитывает SHA-256. Для ограничения параллелизма задайте `JOBS`; это полезно на компьютерах с малым объёмом памяти:

```bash
JOBS=2 Firmware/system/build-image.sh
```

Для полностью чистой пересборки удалите только автоматически созданные каталоги и повторите команду:

```bash
rm -rf Firmware/system/output_gate Firmware/system/buildroot-2026.02.1 Firmware/system/buildroot-2026.02.1.tar.gz
Firmware/system/build-image.sh
```

## Ubuntu и Debian

Установите зависимости, затем используйте общий сценарий. В Ubuntu 24.04 это также путь, используемый CI.

```bash
sudo apt-get update
sudo apt-get install --yes bc bison build-essential ca-certificates cpio file flex git libncurses-dev patch python3 rsync unzip wget xz-utils
Firmware/system/build-image.sh
```

Если установлен только `curl`, это допустимо: `config.sh` использует его вместо `wget` для загрузки Buildroot.

## Fedora

Установите базовые зависимости:

```bash
sudo dnf install --assumeyes bc bison cpio file flex gcc gcc-c++ git make ncurses-devel patch python3 rsync tar unzip wget xz
```

На Fedora с совместимым GCC можно выполнить `Firmware/system/build-image.sh`. На актуальной системе с GCC 16 используйте Podman, чтобы собрать в проверенном окружении Ubuntu 24.04:

```bash
podman build --tag rns-gate-builder --file Firmware/system/Containerfile .
podman run --rm --userns=keep-id --volume "$PWD:/workspace:Z" rns-gate-builder
```

Результат появится в `outsideBuild/sdcard.img`. Если SELinux отключён, суффикс `:Z` можно опустить.

## Windows

Нативная сборка в Windows не поддерживается Buildroot. Используйте Docker Desktop с включённым WSL 2 и выполняйте команды из дистрибутива Ubuntu в WSL, где репозиторий доступен как Linux-каталог:

```bash
docker build --tag rns-gate-builder --file Firmware/system/Containerfile .
docker run --rm --volume "$PWD:/workspace" rns-gate-builder
```

Не размещайте рабочую копию в `/mnt/c`, если важна скорость: сохраните её в домашнем каталоге WSL. После завершения образ будет доступен в `outsideBuild/sdcard.img` внутри WSL и в каталоге репозитория Windows.

## macOS

Нативная сборка macOS не поддерживается: проект и Buildroot рассчитывают на Linux-инструменты. На Intel Mac и Apple Silicon используйте Docker Desktop; Docker выполнит Linux-контейнер с нужными инструментами:

```bash
docker build --tag rns-gate-builder --file Firmware/system/Containerfile .
docker run --rm --volume "$PWD:/workspace" rns-gate-builder
```

На Apple Silicon контейнер эмулирует x86_64, поэтому первая сборка может быть заметно медленнее. Для удобства можно добавить `--platform linux/amd64` к обеим командам.

## Проверка и запись на microSD

Проверьте контрольную сумму перед записью:

```bash
sha256sum --check outsideBuild/sdcard.img.sha256
```

На Linux определите устройство microSD через `lsblk`, размонтируйте его разделы и запишите образ. В примере `/dev/sdX` нужно заменить на реальное устройство карты, **не** на раздел вроде `/dev/sdX1`:

```bash
sudo umount /dev/sdX?* 2>/dev/null || true
sudo dd if=outsideBuild/sdcard.img of=/dev/sdX bs=4M conv=fsync status=progress
sync
```

После записи извлеките карту штатными средствами ОС и вставьте её в Orange Pi Zero.

## Диагностика

- При сбое не удаляйте `Firmware/system/output_gate`: повторный запуск продолжит сборку с последнего успешного шага.
- Полный вывод Buildroot можно получить командой `JOBS=1 make -C Firmware/system/buildroot-2026.02.1 BR2_EXTERNAL="$PWD/Firmware/system/br2_external" O="$PWD/Firmware/system/output_gate" V=1`.
- Если ошибка относится к отсутствующей утилите или библиотеке, установите её для своей ОС и повторите общий сценарий.
- Если проблема вызвана версией системного компилятора, используйте контейнерный путь; он изолирует набор инструментов и совпадает с документированным окружением.