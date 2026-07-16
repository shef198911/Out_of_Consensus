param(
    [string]$ProjectRoot = (Get-Location).Path
)

$ErrorActionPreference = "Stop"
$target = Join-Path $ProjectRoot "gameplay\levels\silent_relay\m5_exploration_flow.gd"

if (-not (Test-Path -LiteralPath $target)) {
    throw "Не найден файл: $target`nЗапусти INSTALL_FIX.bat из корня проекта."
}

$content = [System.IO.File]::ReadAllText($target, [System.Text.Encoding]::UTF8)
$original = $content

$replacements = @(
    @{
        Old = "`tVector2(-500.0, 1526.0),"
        New = "`tVector2(-980.0, 1526.0),"
        Name = "small shard S49"
    },
    @{
        Old = "`tVector2(500.0, 1526.0),"
        New = "`tVector2(980.0, 1526.0),"
        Name = "small shard S50"
    },
    @{
        Old = '{"id": &"L4", "position": Vector2(380.0, 1526.0), "unlock": &"SECTOR"},'
        New = '{"id": &"L4", "position": Vector2(1120.0, 1526.0), "unlock": &"SECTOR"},'
        Name = "large shard L4"
    }
)

foreach ($item in $replacements) {
    if ($content.Contains($item.New)) {
        Write-Host ("Уже исправлено: " + $item.Name)
        continue
    }
    if (-not $content.Contains($item.Old)) {
        throw ("Не найдена ожидаемая строка для " + $item.Name + ". Версия файла отличается от M5.0.6.")
    }
    $content = $content.Replace($item.Old, $item.New)
    Write-Host ("Перенесено: " + $item.Name)
}

if ($content -eq $original) {
    Write-Host "Изменения уже установлены."
    exit 0
}

$backup = "$target.before_relay_shard_fix.bak"
if (-not (Test-Path -LiteralPath $backup)) {
    [System.IO.File]::WriteAllText($backup, $original, [System.Text.UTF8Encoding]::new($false))
    Write-Host "Создан backup: $backup"
}

[System.IO.File]::WriteAllText($target, $content, [System.Text.UTF8Encoding]::new($false))

$check = [System.IO.File]::ReadAllText($target, [System.Text.Encoding]::UTF8)
$required = @(
    "Vector2(-980.0, 1526.0)",
    "Vector2(980.0, 1526.0)",
    'Vector2(1120.0, 1526.0)'
)
foreach ($needle in $required) {
    if (-not $check.Contains($needle)) {
        throw "Проверка после записи не пройдена: $needle"
    }
}

Write-Host ""
Write-Host "M5.0.6 Relay Chamber Shard Fix установлен."
Write-Host "S49, S50 и L4 перенесены из центрального сплошного бокса на доступный пол камеры."
Write-Host "Можно загрузить прежний слот и продолжить проверку."
