# desktop · NixOS 26.11

Рабочая копия находится в `~/nixos-config`. Базовая конфигурация установщика сохранена в `/etc/nixos`. Уточняй путь к flake при каждой сборке. Система и профиль пользователя имеют независимые поколения.

## Вход и загрузка

- F12 → UEFI на Apacer через USB-переходник → NixOS. Для меню systemd-boot удерживай пробел при запуске.
- F12 → Windows Boot Manager на NVMe → Windows. В UEFI Windows стоит первой. Если нужно всегда запускать Linux, порядок можно выбрать в UEFI.
- Apacer содержит NTFS F:, собственный ESP NixOS и Btrfs с подтомами `@`, `@home`, `@nix`. Вынимай Apacer только после выключения ПК. Перед работой с F: в Linux полностью завершай Windows.
- Вход через greetd, рабочая сессия Hyprland. При проблемах с графикой нажми Ctrl+Alt+F3 и войди в консоль.
- SSH работает по ключу ноутбука. Публичная часть в `modules/system/laptop.pub`. Приватный ключ хранится на ноутбуке. IP можно посмотреть через `ip -br -4 addr`.

## Клавиши

| Клавиши | Действие |
| --- | --- |
| Super + Q или Enter | Kitty |
| Super + C | Закрыть окно |
| Super + R или Пробел | Fuzzel |
| Super + E / B / D | Thunar / Firefox / VS Code |
| Super + N / L | Уведомления / блокировка |
| Super + F / V | Полный экран / плавающее окно |
| Super + стрелки | Перевести фокус |
| Super + 1…0 | Рабочие столы 1…10 |
| Super + Shift + 1…0 | Переместить окно |
| Print Screen | Выделить область и скопировать в буфер |
| Alt + Shift | Переключить US и RU |

Super — клавиша Windows. Настройка DP-2 и клавиши хранятся в `home/hyprland.lua`. При смене разъёма проверь имя выхода и доступные режимы через `hyprctl monitors`. Указан режим 1920×1080, 180 Гц, масштаб 1.

## Применение

В каталоге `~/nixos-config` сначала проверь изменения командой `git diff`. Новые файлы добавь в Git через `git add путь`, чтобы Nix включил их во flake.

```bash
cd ~/nixos-config
nix flake check --no-build
nix build .#nixosConfigurations.desktop.config.system.build.toplevel --no-link
sudo nixos-rebuild test --flake .#desktop
sudo nixos-rebuild switch --flake .#desktop
home-manager switch --flake ".#$USER"
```

Проверяй результат после каждой команды. Для правок только в `home/` достаточно последней команды. Проверка без включения профиля пользователя — `nix build ".#homeConfigurations.$USER.activationPackage" --no-link`. Ветки NixOS и Home Manager закреплены в `flake.lock`. При плановом обновлении выполни `nix flake update`, проверь изменения в lock-файле и повтори проверку сборки.

## Откат

1. При проблеме после перезагрузки открой systemd-boot и выбери предыдущее рабочее поколение. Поколение 2 содержит Hyprland, первое — базовую консоль.
2. Для возврата с работающей системы к предыдущему поколению выполни `sudo nixos-rebuild switch --rollback`. Уточни номера через `nixos-rebuild list-generations`.
3. Для профиля пользователя выполни `home-manager generations`. Выбери предыдущий путь из вывода и запусти его файл `/nix/store/…-home-manager-generation/activate`. Восстанови соответствующую ревизию исходников через Git до следующей сборки.
4. Сохраняй рабочие поколения до проверки. Личные файлы, данные Docker и содержимое F: требуют отдельной резервной копии. Копия GPT содержит только разметку диска.

## Разработка

`nix develop ~/nixos-config` открывает оболочку с Node, pnpm, TypeScript и языковым сервером. В каталоге проекта используй его lock-файл. Docker использует сокет пользователя. Проверка — `docker info` и `docker run --rm hello-world`. Для запуска редакторов есть `code .` и `nvim`. При восстановлении на новом диске скопируй снимок версий из `home/lazy-lock.json` в `~/.config/nvim/lazy-lock.json` до первого запуска редактора. В lazy.nvim команда `:Lazy restore` восстанавливает версии из `lazy-lock.json`.

Инструменты `gh` и `codex` ожидают личный вход через `gh auth login` и `codex login`. Данные входа, приватные ключи и пароли Wi-Fi храни отдельно от Git и Nix Store.
