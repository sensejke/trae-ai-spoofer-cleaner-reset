# ============================================
#   Trae IDE Session Cleaner v2.0 (PowerShell)
# ============================================

#Requires -Version 5.1

# Проверка прав администратора
if (-NOT ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Host "[ОШИБКА] Требуются права администратора!" -ForegroundColor Red
    Write-Host "Запустите PowerShell от имени администратора" -ForegroundColor Yellow
    pause
    exit 1
}

# Настройки
$TraePath = "$env:APPDATA\Trae"
$BackupPath = "$env:USERPROFILE\Desktop\Trae_Backups"

# Функции
function Show-Banner {
    Clear-Host
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host "     Trae IDE Session Cleaner v2.0 (PowerShell)                " -ForegroundColor Cyan
    Write-Host "                                                                " -ForegroundColor Cyan
    Write-Host "================================================================" -ForegroundColor Cyan
    Write-Host ""
}

function Test-TraeInstalled {
    if (-not (Test-Path $TraePath)) {
        Write-Host "[!] Trae IDE не найден по пути: $TraePath" -ForegroundColor Yellow
        return $false
    }
    return $true
}

function Stop-TraeIDE {
    Write-Host "[*] Закрытие Trae IDE..." -ForegroundColor Yellow
    $process = Get-Process -Name "Trae" -ErrorAction SilentlyContinue
    if ($process) {
        $process | Stop-Process -Force
        Start-Sleep -Seconds 2
        Write-Host "[OK] Trae IDE закрыт" -ForegroundColor Green
    } else {
        Write-Host "[OK] Trae IDE не запущен" -ForegroundColor Green
    }
}

function New-MachineID {
    return [guid]::NewGuid().ToString()
}

function Get-SystemMachineGuid {
    try {
        $guid = Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Cryptography" -Name "MachineGuid" -ErrorAction Stop
        return $guid.MachineGuid
    } catch {
        return $null
    }
}

function Set-SystemMachineGuid {
    param([string]$NewGuid)
    
    try {
        Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Cryptography" -Name "MachineGuid" -Value $NewGuid -ErrorAction Stop
        Write-Host "[OK] Системный MachineGuid изменён: $NewGuid" -ForegroundColor Green
        Write-Host "[!] ВАЖНО: Может потребоваться перезагрузка системы!" -ForegroundColor Yellow
        return $true
    } catch {
        Write-Host "[ОШИБКА] Не удалось изменить системный MachineGuid: $_" -ForegroundColor Red
        return $false
    }
}

function Set-TraeMachineID {
    param(
        [string]$MachineID,
        [bool]$UpdateRegistry = $true
    )
    
    $machineIdPath = Join-Path $TraePath "machineid"
    $MachineID | Out-File -FilePath $machineIdPath -Encoding ASCII -NoNewline
    Write-Host "[OK] Machine ID (файл) установлен: $MachineID" -ForegroundColor Green
    
    if ($UpdateRegistry) {
        Set-SystemMachineGuid -NewGuid $MachineID | Out-Null
    }
}

function Get-TraeMachineID {
    $machineIdPath = Join-Path $TraePath "machineid"
    if (Test-Path $machineIdPath) {
        return Get-Content $machineIdPath -Raw
    }
    return $null
}

function Clear-TraeSessions {
    Write-Host "[*] Очистка сессий..." -ForegroundColor Yellow
    
    $paths = @(
        "$TraePath\User\globalStorage\state.vscdb",
        "$TraePath\User\globalStorage\state.vscdb.backup",
        "$TraePath\Local State"
    )
    
    foreach ($path in $paths) {
        if (Test-Path $path) {
            Remove-Item $path -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Удалён: $(Split-Path $path -Leaf)" -ForegroundColor Green
        }
    }
}

function Clear-TraeCache {
    Write-Host "[*] Очистка кэша..." -ForegroundColor Yellow
    
    $dirs = @(
        "$TraePath\IndexedDB",
        "$TraePath\Local Storage",
        "$TraePath\Session Storage"
    )
    
    foreach ($dir in $dirs) {
        if (Test-Path $dir) {
            Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Очищен: $(Split-Path $dir -Leaf)" -ForegroundColor Green
        }
    }
}

function Clear-TraeCookies {
    Write-Host "[*] Удаление cookies..." -ForegroundColor Yellow
    
    $cookiePaths = @(
        "$TraePath\Network\Cookies",
        "$TraePath\Network\Cookies-journal"
    )
    
    foreach ($path in $cookiePaths) {
        if (Test-Path $path) {
            Remove-Item $path -Force -ErrorAction SilentlyContinue
            Write-Host "  [OK] Удалён: $(Split-Path $path -Leaf)" -ForegroundColor Green
        }
    }
}

function Clear-StorageJson {
    Write-Host "[*] Очистка storage.json..." -ForegroundColor Yellow
    
    $storagePath = "$TraePath\User\globalStorage\storage.json"
    
    if (Test-Path $storagePath) {
        try {
            $json = Get-Content $storagePath -Raw | ConvertFrom-Json
            
            # Удаляем данные авторизации
            $keysToRemove = @(
                'iCubeAuthInfo://icube.cloudide',
                'iCubeEntitlementInfo://icube.cloudide',
                'iCubeServerData://icube.cloudide',
                'iCubeAuthInfo://usertag'
            )
            
            foreach ($key in $keysToRemove) {
                if ($json.PSObject.Properties.Name -contains $key) {
                    $json.PSObject.Properties.Remove($key)
                }
            }
            
            $json | ConvertTo-Json -Depth 10 | Set-Content $storagePath -Encoding UTF8
            Write-Host "  [OK] storage.json очищен от данных авторизации" -ForegroundColor Green
        } catch {
            Write-Host "  [!] Ошибка при обработке storage.json: $_" -ForegroundColor Red
        }
    }
}

function Update-TelemetryIDs {
    param([string]$MachineID)
    
    Write-Host "[*] Обновление telemetry ID..." -ForegroundColor Yellow
    
    $storagePath = "$TraePath\User\globalStorage\storage.json"
    
    if (Test-Path $storagePath) {
        try {
            $json = Get-Content $storagePath -Raw | ConvertFrom-Json
            
            # Генерируем telemetry.machineId (MD5-подобный хеш)
            $hash = $MachineID.Replace('-', '').Substring(0, 32)
            $json | Add-Member -NotePropertyName 'telemetry.machineId' -NotePropertyValue $hash -Force
            
            # Генерируем telemetry.sqmId (UUID в верхнем регистре с фигурными скобками)
            $sqmId = "{$((New-MachineID).ToUpper())}"
            $json | Add-Member -NotePropertyName 'telemetry.sqmId' -NotePropertyValue $sqmId -Force
            
            # Генерируем telemetry.devDeviceId (обычный UUID)
            $devId = New-MachineID
            $json | Add-Member -NotePropertyName 'telemetry.devDeviceId' -NotePropertyValue $devId -Force
            
            $json | ConvertTo-Json -Depth 10 | Set-Content $storagePath -Encoding UTF8
            Write-Host "  [OK] Telemetry ID обновлены" -ForegroundColor Green
        } catch {
            Write-Host "  [!] Ошибка при обновлении telemetry: $_" -ForegroundColor Red
        }
    }
}

function Backup-TraeData {
    Write-Host "[*] Создание резервной копии..." -ForegroundColor Yellow
    
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $backupDir = Join-Path $BackupPath "Backup_$timestamp"
    
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    
    $filesToBackup = @(
        "$TraePath\machineid",
        "$TraePath\User\globalStorage\storage.json",
        "$TraePath\User\globalStorage\state.vscdb"
    )
    
    foreach ($file in $filesToBackup) {
        if (Test-Path $file) {
            $fileName = Split-Path $file -Leaf
            Copy-Item $file -Destination (Join-Path $backupDir $fileName) -Force
            Write-Host "  [OK] Скопирован: $fileName" -ForegroundColor Green
        }
    }
    
    # Экспорт системного MachineGuid
    try {
        reg export "HKLM\SOFTWARE\Microsoft\Cryptography" "$backupDir\MachineGuid.reg" /y | Out-Null
        Write-Host "  [OK] Экспортирован системный MachineGuid" -ForegroundColor Green
    } catch {
        Write-Host "  [!] Не удалось экспортировать MachineGuid" -ForegroundColor Yellow
    }
    
    Write-Host "[OK] Резервная копия создана: $backupDir" -ForegroundColor Green
}

function Invoke-FullClean {
    Show-Banner
    Write-Host "================================================================" -ForegroundColor Yellow
    Write-Host "              ПОЛНАЯ ОЧИСТКА                                    " -ForegroundColor Yellow
    Write-Host "================================================================" -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "ВНИМАНИЕ! Этот скрипт изменит:" -ForegroundColor Red
    Write-Host "  - Machine ID в файле Trae IDE" -ForegroundColor Yellow
    Write-Host "  - Системный MachineGuid в реестре Windows" -ForegroundColor Yellow
    Write-Host "  - Все сессии и кэш Trae IDE" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Изменение системного MachineGuid может:" -ForegroundColor Red
    Write-Host "  - Нарушить активацию Windows" -ForegroundColor Yellow
    Write-Host "  - Сломать лицензии других программ" -ForegroundColor Yellow
    Write-Host "  - Вызвать проблемы с обновлениями" -ForegroundColor Yellow
    Write-Host ""
    
    $confirm = Read-Host "Вы уверены? Введите YES для продолжения"
    if ($confirm -ne 'YES') {
        return
    }
    
    Write-Host ""
    Write-Host "[1/8] Закрытие Trae IDE..." -ForegroundColor Cyan
    Stop-TraeIDE
    
    Write-Host ""
    Write-Host "[2/8] Генерация нового Machine ID..." -ForegroundColor Cyan
    $newMachineId = New-MachineID
    $machineIdPath = Join-Path $TraePath "machineid"
    $newMachineId | Out-File -FilePath $machineIdPath -Encoding ASCII -NoNewline
    Write-Host "[OK] Новый Machine ID: $newMachineId" -ForegroundColor Green
    
    Write-Host ""
    Write-Host "[3/8] Изменение системного MachineGuid в реестре..." -ForegroundColor Cyan
    Set-SystemMachineGuid -NewGuid $newMachineId
    
    Write-Host ""
    Write-Host "[4/8] Очистка баз данных сессий..." -ForegroundColor Cyan
    Clear-TraeSessions
    
    Write-Host ""
    Write-Host "[5/8] Очистка хранилищ данных..." -ForegroundColor Cyan
    Clear-TraeCache
    
    Write-Host ""
    Write-Host "[6/8] Удаление cookies..." -ForegroundColor Cyan
    Clear-TraeCookies
    
    Write-Host ""
    Write-Host "[7/8] Очистка storage.json от данных авторизации..." -ForegroundColor Cyan
    Clear-StorageJson
    
    Write-Host ""
    Write-Host "[8/8] Генерация новых telemetry ID..." -ForegroundColor Cyan
    Update-TelemetryIDs -MachineID $newMachineId
    
    Write-Host ""
    Write-Host "================================================================" -ForegroundColor Green
    Write-Host "           ПОЛНАЯ ОЧИСТКА ЗАВЕРШЕНА!                            " -ForegroundColor Green
    Write-Host "================================================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "Machine ID изменён: $newMachineId" -ForegroundColor White
    Write-Host "Системный MachineGuid изменён в реестре" -ForegroundColor White
    Write-Host "Все сессии и кэш очищены" -ForegroundColor White
    Write-Host "Telemetry ID обновлены" -ForegroundColor White
    Write-Host ""
    Write-Host "Trae IDE теперь в состоянии 'как после установки'" -ForegroundColor Cyan
    Write-Host "Потребуется повторный вход в аккаунт" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "РЕКОМЕНДУЕТСЯ ПЕРЕЗАГРУЗИТЬ КОМПЬЮТЕР!" -ForegroundColor Yellow
    Write-Host ""
    pause
}

function Show-Menu {
    while ($true) {
        Show-Banner
        
        Write-Host "================================================================" -ForegroundColor White
        Write-Host "              ВЫБЕРИТЕ ДЕЙСТВИЕ                                 " -ForegroundColor White
        Write-Host "================================================================" -ForegroundColor White
        Write-Host ""
        Write-Host " [1] Полная очистка       " -ForegroundColor Cyan
        Write-Host " [2] Только очистка сессий" -ForegroundColor Cyan
        Write-Host " [3] Только смена Machine ID" -ForegroundColor Cyan
        Write-Host " [4] Только очистка кэша" -ForegroundColor Cyan
        Write-Host " [5] Показать текущий Machine ID" -ForegroundColor Cyan
        Write-Host " [6] Показать системный MachineGuid" -ForegroundColor Cyan
        Write-Host " [7] Резервная копия данных" -ForegroundColor Cyan
        Write-Host " [8] Показать информацию о Trae IDE" -ForegroundColor Cyan
        Write-Host " [0] Выход" -ForegroundColor Red
        Write-Host ""
        
        $choice = Read-Host "Ваш выбор"
        
        switch ($choice) {
            "1" { Invoke-FullClean }
            "2" {
                Show-Banner
                Stop-TraeIDE
                Write-Host ""
                Clear-TraeSessions
                Write-Host ""
                pause
            }
            "3" {
                Show-Banner
                $currentId = Get-TraeMachineID
                $systemGuid = Get-SystemMachineGuid
                
                if ($currentId) {
                    Write-Host "Текущий Machine ID (файл): $currentId" -ForegroundColor Yellow
                }
                if ($systemGuid) {
                    Write-Host "Системный MachineGuid (реестр): $systemGuid" -ForegroundColor Yellow
                }
                
                Write-Host ""
                Write-Host "Выберите действие:" -ForegroundColor White
                Write-Host " [1] Сгенерировать новый ID (файл + реестр)" -ForegroundColor Cyan
                Write-Host " [2] Сгенерировать новый ID (только файл)" -ForegroundColor Cyan
                Write-Host " [3] Ввести свой ID" -ForegroundColor Cyan
                Write-Host " [0] Назад" -ForegroundColor Red
                Write-Host ""
                
                $midChoice = Read-Host "Ваш выбор"
                
                switch ($midChoice) {
                    "1" {
                        $newId = New-MachineID
                        Set-TraeMachineID -MachineID $newId -UpdateRegistry $true
                        Write-Host ""
                        Write-Host "[!] Рекомендуется перезагрузить компьютер" -ForegroundColor Yellow
                        Write-Host ""
                        pause
                    }
                    "2" {
                        $newId = New-MachineID
                        Set-TraeMachineID -MachineID $newId -UpdateRegistry $false
                        Write-Host "[i] Системный MachineGuid не изменён" -ForegroundColor Cyan
                        Write-Host ""
                        pause
                    }
                    "3" {
                        Write-Host ""
                        $customId = Read-Host "Введите Machine ID (формат: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx)"
                        Set-TraeMachineID -MachineID $customId -UpdateRegistry $false
                        Write-Host ""
                        $changeReg = Read-Host "Изменить также системный MachineGuid? (Y/N)"
                        if ($changeReg -eq 'Y' -or $changeReg -eq 'y') {
                            Set-SystemMachineGuid -NewGuid $customId
                        }
                        Write-Host ""
                        pause
                    }
                }
            }
            "4" {
                Show-Banner
                Clear-TraeCache
                Clear-TraeCookies
                Write-Host ""
                pause
            }
            "5" {
                Show-Banner
                $currentId = Get-TraeMachineID
                if ($currentId) {
                    Write-Host "Machine ID (файл Trae): $currentId" -ForegroundColor Green
                } else {
                    Write-Host "[!] Machine ID не найден" -ForegroundColor Red
                }
                Write-Host ""
                Write-Host "Путь: $TraePath\machineid" -ForegroundColor Gray
                Write-Host ""
                pause
            }
            "6" {
                Show-Banner
                $systemGuid = Get-SystemMachineGuid
                if ($systemGuid) {
                    Write-Host "Системный MachineGuid: $systemGuid" -ForegroundColor Green
                } else {
                    Write-Host "[!] Не удалось прочитать системный MachineGuid" -ForegroundColor Red
                }
                Write-Host ""
                Write-Host "Путь: HKLM\SOFTWARE\Microsoft\Cryptography\MachineGuid" -ForegroundColor Gray
                Write-Host ""
                pause
            }
            "7" {
                Show-Banner
                Backup-TraeData
                Write-Host ""
                pause
            }
            "8" {
                Show-Banner
                Write-Host "Информация о Trae IDE:" -ForegroundColor Cyan
                Write-Host "  Путь: $TraePath" -ForegroundColor White
                Write-Host "  Machine ID: $(Get-TraeMachineID)" -ForegroundColor White
                Write-Host "  Системный GUID: $(Get-SystemMachineGuid)" -ForegroundColor White
                Write-Host "  Процесс запущен: $((Get-Process -Name 'Trae' -ErrorAction SilentlyContinue) -ne $null)" -ForegroundColor White
                Write-Host ""
                
                if (Test-Path $TraePath) {
                    $storageSize = (Get-ChildItem $TraePath -Recurse -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum / 1MB
                    Write-Host "  Размер данных: $([math]::Round($storageSize, 2)) MB" -ForegroundColor White
                }
                Write-Host ""
                pause
            }
            "0" {
                Write-Host ""
                Write-Host "До свидания!" -ForegroundColor Green
                Start-Sleep -Seconds 1
                exit 0
            }
            default {
                Write-Host ""
                Write-Host "[!] Неверный выбор" -ForegroundColor Red
                Start-Sleep -Seconds 1
            }
        }
    }
}

# Главная программа
if (-not (Test-TraeInstalled)) {
    Write-Host ""
    Write-Host "Установите Trae IDE или укажите правильный путь" -ForegroundColor Yellow
    pause
    exit 1
}

Show-Menu
