# Первый запуск M0

## 1. Что установить

1. Godot Engine **4.7 stable, Standard, Windows x86_64**. Не скачивайте .NET-версию.
2. GitHub Desktop для Windows.
3. Учётная запись GitHub, если её ещё нет.

Никакие кошельки, Unichain RPC, платные API, серверы и банковские данные сейчас не нужны.

## 2. Куда распаковать проект

Создайте обычную папку без кириллицы и облачной синхронизации, например:

`D:\GameDev\Out_of_Consensus`

Распакуйте в неё содержимое архива так, чтобы файл `project.godot` лежал прямо внутри этой папки.

Неправильно:

`D:\GameDev\Out_of_Consensus\Out_of_Consensus_M0\project.godot`

Правильно:

`D:\GameDev\Out_of_Consensus\project.godot`

## 3. Как открыть

1. Запустите Godot 4.7.
2. Нажмите **Import**.
3. Выберите `D:\GameDev\Out_of_Consensus\project.godot`.
4. Нажмите **Import & Edit**.
5. После импорта нажмите **F6** только для отдельных сцен или **F5** для запуска проекта.

При F5 должно открыться меню `OUT OF CONSENSUS` с меткой `M0 EMPTY SHELL`.

## 4. Что проверить

- `New Game` создаёт локальный тестовый слот.
- `Continue` после этого становится доступной.
- `Settings` меняет громкость и полноэкранный режим.
- `Open Test Room` открывает пустую комнату M1.
- `Back to Main Menu` возвращает в меню.
- В правом верхнем углу debug-сборки видно количество Autoload-сервисов.

## 5. Экспорт

Для экспорта один раз установите шаблоны:

`Editor -> Manage Export Templates -> Download and Install`

Затем:

`Project -> Export -> Windows Desktop -> Export Project`

и отдельно:

`Project -> Export -> Web -> Export Project`

Готовые сборки по умолчанию сохраняются вне проекта:

`D:\GameDev\Out_of_Consensus_Builds\Windows`

`D:\GameDev\Out_of_Consensus_Builds\Web`

## 6. GitHub

1. Откройте GitHub Desktop.
2. `File -> Add Local Repository`.
3. Укажите `D:\GameDev\Out_of_Consensus`.
4. Если программа сообщит, что репозитория нет, выберите создание репозитория в этой папке.
5. Имя: `out-of-consensus`.
6. Description: `2D action-platformer built with Godot 4`.
7. Репозиторий сначала публикуйте как **Private**.
8. Первый commit: `M0: create empty shell project`.

Не добавляйте лицензию GitHub автоматически и не создавайте новый README при публикации: они уже есть в проекте.
