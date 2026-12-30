# Scripts

Автоматизированные скрипты для установки и обслуживания системы.

## Файлы

### setup.sh
**Главный скрипт установки окружения**

Автоматически устанавливает и настраивает:
- Xcode Command Line Tools (если их нет)
- Homebrew и все пакеты
- Oh My Zsh с кастомной темой
- Git конфигурацию, подпись коммитов (если GPG-ключ уже есть)
- Git completion
- SSH ключи
- mise runtime manager
- Копирует все конфигурационные файлы
- Раскладки ABC + Russian - PC, Cmd+Space для переключения языка, Spotlight выключен
- Оконные хоткеи macOS: Cmd+Opt со стрелками, F и C
- Asyar: запуск по Ctrl+Space, скрипты из `asyar/scripts/`

**Использование:**
```bash
# Полная интерактивная установка
./scripts/setup.sh

# Неинтерактивный режим (все yes по умолчанию)
./scripts/setup.sh --non-interactive

# Пропустить определённые шаги
./scripts/setup.sh --skip-homebrew
./scripts/setup.sh --skip-apps
./scripts/setup.sh --skip-shell
./scripts/setup.sh --skip-git-completion
./scripts/setup.sh --skip-macos

# Только обновить конфиги (без установки пакетов)
./scripts/setup.sh --skip-homebrew --skip-apps --skip-shell --non-interactive
```

**Особенности:**
- Идемпотентный (можно запускать несколько раз)
- Создаёт бэкапы перед заменой файлов
- Поддержка Apple Silicon и Intel Mac
- Цветной вывод и понятные сообщения

### brew_upgrade_logged.sh
**Ручное обновление Homebrew с красивым выводом**

Выполняет:
- `brew update` - обновить сам Homebrew
- `brew outdated` - показать устаревшие пакеты
- `brew upgrade` - обновить все пакеты
- `brew cleanup` - очистка
- `brew autoremove` - удаление неиспользуемых зависимостей
- `brew doctor` - проверка здоровья

**Использование:**
```bash
./scripts/brew_upgrade_logged.sh
```

### brew_upgrade_cron.sh
**Автоматическое обновление Homebrew для launchd/cron**

Отличия от ручной версии:
- Логирование с ротацией по дате: `~/Library/Logs/homebrew-cron/`
- Три типа уведомлений через macOS Notification Center:
  - **Outdated:** если есть пакеты для обновления
  - **Doctor:** если обнаружены проблемы
  - **Финальное:** успех или ошибка всего процесса
- Автоматическое определение архитектуры (Apple Silicon/Intel)
- Обработка ошибок на каждом этапе

**Использование:**
```bash
# Ручной запуск для тестирования
./scripts/brew_upgrade_cron.sh

# Или запускается автоматически через launchd
```

### install_homebrew_autoupdate.sh
**Автоматическая установка launchd задачи для Homebrew**

Настраивает и устанавливает автоматические обновления Homebrew:
- Заменяет `$HOME` на реальный путь пользователя
- Создаёт директорию для логов
- Загружает launchd задачу
- Показывает команды управления

**Использование:**
```bash
./scripts/install_homebrew_autoupdate.sh
```

### com.user.homebrew-autoupdate.plist
**Конфигурация launchd для автоматических обновлений**

- Запускает `brew_upgrade_cron.sh` каждый день в 10:00
- Логирует в `~/Library/Logs/homebrew-cron/`
- Правильная настройка PATH для Homebrew
- Nice level 1 (низкий приоритет)
- Использует переменные `$HOME` (заменяются скриптом установки)

**Рекомендуемая установка:**
```bash
./scripts/install_homebrew_autoupdate.sh
```

**Ручная установка:**
```bash
sed "s|\$HOME|$HOME|g" scripts/com.user.homebrew-autoupdate.plist > ~/Library/LaunchAgents/com.user.homebrew-autoupdate.plist
launchctl load ~/Library/LaunchAgents/com.user.homebrew-autoupdate.plist
```

**Управление:**
```bash
# Запустить сейчас
launchctl start com.user.homebrew-autoupdate

# Остановить
launchctl stop com.user.homebrew-autoupdate

# Выгрузить (отключить)
launchctl unload ~/Library/LaunchAgents/com.user.homebrew-autoupdate.plist

# Загрузить (включить)
launchctl load ~/Library/LaunchAgents/com.user.homebrew-autoupdate.plist

# Проверить статус
launchctl list | grep homebrew
```

Подробнее см. **[../docs/HOMEBREW_AUTOUPDATE.md](../docs/HOMEBREW_AUTOUPDATE.md)**

## Требования

- macOS (Darwin)
- Bash
- Для автоматических обновлений: настроить launchd
- Для уведомлений: разрешить Terminal.app/Ghostty отправлять уведомления в System Settings
