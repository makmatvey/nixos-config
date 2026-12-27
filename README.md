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
| [home/desktop.nix](home/desktop.nix) | Приложения и настройки рабочего стола |
| [home/hyprland.lua](home/hyprland.lua) | Горячие клавиши и монитор MSI G255F, 1920×1080 при 180 Гц |
| [home/dock.py](home/dock.py) | Док и меню приложений |

**Super + F1** открывает список сочетаний клавиш. **Super + Enter** запускает Kitty, **Super + Space** открывает поиск приложений.

## Откат

Для отката системы выполни `sudo nixos-rebuild switch --rollback`. Для отката Home Manager найди предыдущее поколение через `home-manager generations` и запусти `activate` из его каталога.
