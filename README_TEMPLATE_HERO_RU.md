# Подмена: бег/остановка/прыжок -> template male hero (ради прикола)

Заменяет ТОЛЬКО у игрока анимации: run (бег), idle (остановка), jump_start, jump_rise, fall_loop, land (прыжок).
Остальные анимации Рины НЕ тронуты. От прежнего бега Рины ничего не осталось.

## Что внутри (только изменённые файлы)
- gameplay/player/rin_v002/assets/animations/base/run/frame_00..07.png  (8 кадров)
- gameplay/player/rin_v002/assets/animations/base/idle/frame_00.png
- gameplay/player/rin_v002/assets/animations/base/jump_start/frame_00..02.png
- gameplay/player/rin_v002/assets/animations/base/jump_rise/frame_00..01.png
- gameplay/player/rin_v002/assets/animations/base/fall_loop/frame_00..01.png
- gameplay/player/rin_v002/assets/animations/base/land/frame_00..02.png
- gameplay/player/rin_v002/rin_run_smoothing_patch.gd  (нейтрализован, чтобы бег шёл на 12 fps)

## Геометрия
Кадры 144x144, персонаж отмасштабирован ~x2.68 под рост Рины (~83 px), стопы на базовой линии Y=115, центр X=72.
Фаза полёта бега сохранена (кадры 3 и 7 подняты).

## Установка
1. Распаковать в корень проекта с заменой.
2. Открыть проект в Godot (если кадры старые - удалить .godot/imported/ и переоткрыть).
3. F5/F6, побегать/попрыгать.

Источник кадров: template_free (male_hero_template), см. LICENSE.txt из исходного архива.
