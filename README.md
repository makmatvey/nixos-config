# NixOS 26.11 · Hyprland

Мой конфиг для настольного ПК. SDDM для входа, Waybar и собственный док для запуска приложений. Настройки пользователя и программы собраны в Home Manager.

## Применение

Перед установкой на другой ПК замени [конфигурацию оборудования](hosts/desktop/hardware-configuration.nix) и [SSH-ключ](modules/system/laptop.pub) на свои.

```bash
cd ~/nixos-config
sudo nixos-rebuild switch --flake .#desktop
home-manager switch --flake .#makmatvey
```

Если менял только `home/`, достаточно последней команды. Новые файлы добавь через `git add`, чтобы Nix включил их в сборку.

## Где что менять

| Файл | Настройки |
| --- | --- |
| [hosts/desktop/default.nix](hosts/desktop/default.nix) | Системные модули |
| [hosts/desktop/performance.nix](hosts/desktop/performance.nix) | Запись на SSD, zram, питание Wi-Fi и ресурсы сборок Nix |
| [modules/hardware/desktop.nix](modules/hardware/desktop.nix) | Ядро, AMD P-State, NVIDIA и правила udev для Apacer |
| [home/desktop.nix](home/desktop.nix) | Приложения и настройки рабочего стола |
| [home/hyprland.lua](home/hyprland.lua) | Горячие клавиши и монитор MSI G255F, 1920×1080 при 180 Гц |
| [home/dock.py](home/dock.py) | Док и меню приложений |

**Super + F1** открывает список сочетаний клавиш. **Super + Enter** запускает Kitty, **Super + Space** открывает поиск приложений.

## Проверка производительности

После правок udev в initrd используй `sudo nixos-rebuild boot --flake .#desktop` и перезагрузись. Для этих настроек достаточно системной сборки. После загрузки проверь значения.

```bash
lsblk -d -o NAME,MODEL,ROTA,SCHED
grep . /sys/block/sd*/queue/{rotational,wbt_lat_usec}
sysctl vm.dirty_background_bytes vm.dirty_bytes vm.swappiness vm.page-cluster
nix config show | grep -E '^(cores|max-jobs) '
systemctl show nix-daemon.service -p Slice
```

Для Apacer AS350 на ядре 7.4 ожидаются `rotational=0` и `wbt_lat_usec=2000`. Пороги записи составляют 64 и 256 МиБ. Параметры `swappiness=120` и `page-cluster=0` действуют только при использовании zram без дискового swap и без выгрузки zram на диск.

Nix запускает до двух локальных сборок и передаёт каждой `NIX_BUILD_CORES=6`. При конкуренции за CPU у `nixbuild.slice` половина веса `user.slice`. Для одной большой сборки можно разово передать `nix build` параметры `--max-jobs 1 --cores 12`.

## Откат

Для отката системы выполни `sudo nixos-rebuild switch --rollback`. Для отката Home Manager найди предыдущее поколение через `home-manager generations` и запусти `activate` из его каталога.
