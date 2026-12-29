# NixOS — рабочий стол на Hyprland

![NixOS](https://img.shields.io/badge/NixOS-26.11-5277C3?logo=nixos&logoColor=white)
![Hyprland](https://img.shields.io/badge/Hyprland-Wayland-00A4A6?logo=hyprland&logoColor=white)
![Home Manager](https://img.shields.io/badge/Home_Manager-26.11-7EBAE4?logo=nixos&logoColor=white)
![Python](https://img.shields.io/badge/Python-Dock-3776AB?logo=python&logoColor=white)

Конфигурация NixOS с панелью Waybar, собственным доком на Python и меню приложений. Система и пользовательское окружение собираются отдельно через **Nix Flakes**.

## 📂 Где что настроить

| Компонент | Файлы |
| --- | --- |
| Система | [Хост](hosts/desktop/) · [Драйверы](modules/hardware/desktop.nix) · [Производительность](hosts/desktop/performance.nix) |
| Рабочий стол | [Hyprland](home/hyprland.lua) · [Waybar](home/waybar.json) · [Док](home/dock.py) |
| Приложения | [Home Manager](home/default.nix) · [Настройки программ](home/desktop.nix) |

## 🚀 Как применить

```bash
git clone https://github.com/makmatvey/nixos-config.git
cd nixos-config
```

> **Перед сборкой** замените [конфигурацию оборудования](hosts/desktop/hardware-configuration.nix) и [публичный SSH-ключ](modules/system/laptop.pub) на свои. Проверьте драйверы AMD и NVIDIA. Замените `makmatvey` на своё имя пользователя в [flake.nix](flake.nix), [системе](modules/system/base.nix), [Home Manager](home/default.nix) и [теме SDDM](modules/desktop/login.qml).

Если создали новые файлы, добавьте их через `git add` перед сборкой.

```bash
sudo nixos-rebuild switch --flake .#desktop
home-manager switch --flake ".#$USER"
```

Если меняли только `home/`, достаточно второй команды.

## ⌨️ Горячие клавиши

| Сочетание | Действие |
| --- | --- |
| <kbd>Super</kbd> + <kbd>Space</kbd> | Найти приложение |
| <kbd>Super</kbd> + <kbd>Enter</kbd> | Открыть Kitty |
| <kbd>Super</kbd> + <kbd>F1</kbd> | Показать [все сочетания](home/shortcuts.txt) |
