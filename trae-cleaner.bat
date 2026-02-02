@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

:: ============================================
::   Trae IDE Session Cleaner
:: ============================================

color 0A
title Trae IDE Session Cleaner v2.0

echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║     Trae IDE Session Cleaner                           ║
echo ╚════════════════════════════════════════════════════════╝
echo.

:: Проверка прав администратора
net session >nul 2>&1
if %errorLevel% neq 0 (
    color 0C
    echo [ОШИБКА] Требуются права администратора!
    echo.
    echo Запустите скрипт от имени администратора:
    echo 1. Правой кнопкой на файл
    echo 2. "Запуск от имени администратора"
    echo.
    pause
    exit /b 1
)

echo [✓] Права администратора получены
echo.

:: Путь к данным Trae IDE
set "TRAE_PATH=%APPDATA%\Trae"

:: Проверка существования папки
if not exist "%TRAE_PATH%" (
    color 0E
    echo [!] Папка Trae IDE не найдена: %TRAE_PATH%
    echo.
    echo Возможно, Trae IDE не установлен или использует другой путь.
    echo.
    pause
    exit /b 1
)

echo [✓] Найдена папка Trae IDE: %TRAE_PATH%
echo.

:: Меню выбора действий
:MENU
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║              ВЫБЕРИТЕ ДЕЙСТВИЕ                         ║
echo ╚════════════════════════════════════════════════════════╝
echo.
echo  [1] Полная очистка
echo  [2] Только очистка сессий
echo  [3] Только смена Machine ID
echo  [4] Только очистка кэша
echo  [5] Показать текущий Machine ID
echo  [6] Показать системный MachineGuid
echo  [7] Резервная копия данных
echo  [0] Выход
echo.
set /p "choice=Ваш выбор: "

if "%choice%"=="1" goto FULL_CLEAN
if "%choice%"=="2" goto CLEAN_SESSIONS
if "%choice%"=="3" goto CHANGE_MACHINE_ID
if "%choice%"=="4" goto CLEAN_CACHE
if "%choice%"=="5" goto SHOW_MACHINE_ID
if "%choice%"=="6" goto SHOW_SYSTEM_GUID
if "%choice%"=="7" goto BACKUP
if "%choice%"=="0" goto END
goto MENU

:: ============================================
:: ПОЛНАЯ ОЧИСТКА 
:: ============================================
:FULL_CLEAN
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║         ПОЛНАЯ ОЧИСТКА                                 ║
echo ╚════════════════════════════════════════════════════════╝
echo.
echo ВНИМАНИЕ! Этот скрипт изменит:
echo  - Machine ID в файле Trae IDE
echo  - Системный MachineGuid в реестре Windows
echo  - Все сессии и кэш Trae IDE
echo.
echo Изменение системного MachineGuid может:
echo  - Нарушить активацию Windows
echo  - Сломать лицензии других программ
echo  - Вызвать проблемы с обновлениями
echo.
set /p "confirm=Вы уверены? Введите YES для продолжения: "
if /i not "%confirm%"=="YES" goto MENU

echo.
echo [1/8] Закрытие Trae IDE...
tasklist /FI "IMAGENAME eq Trae.exe" 2>NUL | find /I /N "Trae.exe">NUL
if "%ERRORLEVEL%"=="0" (
    taskkill /IM Trae.exe /F >nul 2>&1
    timeout /t 2 /nobreak >nul
    echo [✓] Trae IDE закрыт
) else (
    echo [✓] Trae IDE не запущен
)

echo.
echo [2/8] Генерация нового Machine ID...
call :GENERATE_UUID NEW_MACHINE_ID
echo %NEW_MACHINE_ID%> "%TRAE_PATH%\machineid"
echo [✓] Новый Machine ID: %NEW_MACHINE_ID%

echo.
echo [3/8] Изменение системного MachineGuid в реестре...
reg add "HKLM\SOFTWARE\Microsoft\Cryptography" /v MachineGuid /t REG_SZ /d "%NEW_MACHINE_ID%" /f >nul 2>&1
if %errorLevel% equ 0 (
    echo [✓] Системный MachineGuid изменён: %NEW_MACHINE_ID%
    echo [!] ВАЖНО: Может потребоваться перезагрузка системы!
) else (
    color 0E
    echo [✗] Не удалось изменить системный MachineGuid
    echo [!] Убедитесь, что скрипт запущен от администратора
)

echo.
echo [4/8] Очистка баз данных сессий...
if exist "%TRAE_PATH%\User\globalStorage\state.vscdb" (
    del /F /Q "%TRAE_PATH%\User\globalStorage\state.vscdb" >nul 2>&1
    echo [✓] Удалён state.vscdb
)
if exist "%TRAE_PATH%\User\globalStorage\state.vscdb.backup" (
    del /F /Q "%TRAE_PATH%\User\globalStorage\state.vscdb.backup" >nul 2>&1
    echo [✓] Удалён state.vscdb.backup
)

echo.
echo [5/8] Очистка хранилищ данных...
if exist "%TRAE_PATH%\Local State" (
    del /F /Q "%TRAE_PATH%\Local State" >nul 2>&1
    echo [✓] Удалён Local State
)
if exist "%TRAE_PATH%\IndexedDB" (
    rd /S /Q "%TRAE_PATH%\IndexedDB" >nul 2>&1
    echo [✓] Очищен IndexedDB
)
if exist "%TRAE_PATH%\Local Storage" (
    rd /S /Q "%TRAE_PATH%\Local Storage" >nul 2>&1
    echo [✓] Очищен Local Storage
)
if exist "%TRAE_PATH%\Session Storage" (
    rd /S /Q "%TRAE_PATH%\Session Storage" >nul 2>&1
    echo [✓] Очищен Session Storage
)

echo.
echo [6/8] Удаление cookies...
if exist "%TRAE_PATH%\Network\Cookies" (
    del /F /Q "%TRAE_PATH%\Network\Cookies" >nul 2>&1
    echo [✓] Удалены Cookies
)
if exist "%TRAE_PATH%\Network\Cookies-journal" (
    del /F /Q "%TRAE_PATH%\Network\Cookies-journal" >nul 2>&1
    echo [✓] Удалён Cookies-journal
)

echo.
echo [7/8] Очистка storage.json от данных авторизации...
call :CLEAN_STORAGE_JSON

echo.
echo [8/8] Генерация новых telemetry ID...
call :UPDATE_TELEMETRY_IDS "%NEW_MACHINE_ID%"

echo.
color 0A
echo ╔════════════════════════════════════════════════════════╗
echo ║           ПОЛНАЯ ОЧИСТКА ЗАВЕРШЕНА!                    ║
echo ╚════════════════════════════════════════════════════════╝
echo.
echo Machine ID изменён: %NEW_MACHINE_ID%
echo Системный MachineGuid изменён в реестре
echo Все сессии и кэш очищены
echo Telemetry ID обновлены
echo.
echo Trae IDE теперь в состоянии "как после установки"
echo Потребуется повторный вход в аккаунт
echo.
echo РЕКОМЕНДУЕТСЯ ПЕРЕЗАГРУЗИТЬ КОМПЬЮТЕР!
echo.
pause
goto MENU

:: ============================================
:: ОЧИСТКА ТОЛЬКО СЕССИЙ
:: ============================================
:CLEAN_SESSIONS
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║           ОЧИСТКА СЕССИЙ                               ║
echo ╚════════════════════════════════════════════════════════╝
echo.

echo [1/3] Закрытие Trae IDE...
taskkill /IM Trae.exe /F >nul 2>&1
timeout /t 1 /nobreak >nul
echo [✓] Готово

echo.
echo [2/3] Удаление баз данных сессий...
del /F /Q "%TRAE_PATH%\User\globalStorage\state.vscdb*" >nul 2>&1
echo [✓] Готово

echo.
echo [3/3] Очистка Session Storage...
rd /S /Q "%TRAE_PATH%\Session Storage" >nul 2>&1
echo [✓] Готово

echo.
echo [✓] Сессии очищены!
echo.
pause
goto MENU

:: ============================================
:: СМЕНА MACHINE ID
:: ============================================
:CHANGE_MACHINE_ID
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║           СМЕНА MACHINE ID                             ║
echo ╚════════════════════════════════════════════════════════╝
echo.

if exist "%TRAE_PATH%\machineid" (
    set /p OLD_ID=<"%TRAE_PATH%\machineid"
    echo Текущий Machine ID (файл): !OLD_ID!
)

echo.
for /f "tokens=3" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Cryptography" /v MachineGuid 2^>nul ^| find "MachineGuid"') do set "SYS_GUID=%%a"
if defined SYS_GUID (
    echo Системный MachineGuid (реестр): !SYS_GUID!
)

echo.
echo Выберите действие:
echo  [1] Сгенерировать новый ID (файл + реестр)
echo  [2] Сгенерировать новый ID (только файл)
echo  [3] Ввести свой ID
echo  [0] Назад
echo.
set /p "mid_choice=Ваш выбор: "

if "%mid_choice%"=="1" (
    call :GENERATE_UUID NEW_ID
    echo !NEW_ID!> "%TRAE_PATH%\machineid"
    reg add "HKLM\SOFTWARE\Microsoft\Cryptography" /v MachineGuid /t REG_SZ /d "!NEW_ID!" /f >nul 2>&1
    if %errorLevel% equ 0 (
        echo.
        echo [✓] Machine ID (файл): !NEW_ID!
        echo [✓] Системный MachineGuid (реестр): !NEW_ID!
        echo [!] Рекомендуется перезагрузить компьютер
    ) else (
        echo.
        echo [✓] Machine ID (файл): !NEW_ID!
        echo [✗] Системный MachineGuid не изменён (нет прав)
    )
    echo.
    pause
    goto MENU
)

if "%mid_choice%"=="2" (
    call :GENERATE_UUID NEW_ID
    echo !NEW_ID!> "%TRAE_PATH%\machineid"
    echo.
    echo [✓] Machine ID (файл): !NEW_ID!
    echo [i] Системный MachineGuid не изменён
    echo.
    pause
    goto MENU
)

if "%mid_choice%"=="3" (
    echo.
    set /p "CUSTOM_ID=Введите Machine ID (формат: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx): "
    echo !CUSTOM_ID!> "%TRAE_PATH%\machineid"
    echo.
    echo [✓] Machine ID установлен: !CUSTOM_ID!
    echo.
    set /p "change_reg=Изменить также системный MachineGuid? (Y/N): "
    if /i "!change_reg!"=="Y" (
        reg add "HKLM\SOFTWARE\Microsoft\Cryptography" /v MachineGuid /t REG_SZ /d "!CUSTOM_ID!" /f >nul 2>&1
        if %errorLevel% equ 0 (
            echo [✓] Системный MachineGuid изменён
        ) else (
            echo [✗] Системный MachineGuid не изменён (нет прав)
        )
    )
    echo.
    pause
    goto MENU
)

goto MENU

:: ============================================
:: ОЧИСТКА КЭША
:: ============================================
:CLEAN_CACHE
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║           ОЧИСТКА КЭША                                 ║
echo ╚════════════════════════════════════════════════════════╝
echo.

echo Очистка IndexedDB...
rd /S /Q "%TRAE_PATH%\IndexedDB" >nul 2>&1
echo [✓] Готово

echo.
echo Очистка Local Storage...
rd /S /Q "%TRAE_PATH%\Local Storage" >nul 2>&1
echo [✓] Готово

echo.
echo Очистка Cookies...
del /F /Q "%TRAE_PATH%\Network\Cookies*" >nul 2>&1
echo [✓] Готово

echo.
echo [✓] Кэш очищен!
echo.
pause
goto MENU

:: ============================================
:: ПОКАЗАТЬ MACHINE ID
:: ============================================
:SHOW_MACHINE_ID
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║           ТЕКУЩИЙ MACHINE ID                           ║
echo ╚════════════════════════════════════════════════════════╝
echo.

if exist "%TRAE_PATH%\machineid" (
    set /p CURRENT_ID=<"%TRAE_PATH%\machineid"
    echo Machine ID (файл Trae): !CURRENT_ID!
) else (
    echo [!] Файл machineid не найден
)

echo.
echo Путь: %TRAE_PATH%\machineid
echo.
pause
goto MENU

:: ============================================
:: ПОКАЗАТЬ СИСТЕМНЫЙ GUID
:: ============================================
:SHOW_SYSTEM_GUID
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║           СИСТЕМНЫЙ MACHINEGUID                        ║
echo ╚════════════════════════════════════════════════════════╝
echo.

for /f "tokens=3" %%a in ('reg query "HKLM\SOFTWARE\Microsoft\Cryptography" /v MachineGuid 2^>nul ^| find "MachineGuid"') do set "SYS_GUID=%%a"
if defined SYS_GUID (
    echo Системный MachineGuid: !SYS_GUID!
) else (
    echo [!] Не удалось прочитать системный MachineGuid
)

echo.
echo Путь: HKLM\SOFTWARE\Microsoft\Cryptography\MachineGuid
echo.
pause
goto MENU

:: ============================================
:: РЕЗЕРВНАЯ КОПИЯ
:: ============================================
:BACKUP
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║           РЕЗЕРВНАЯ КОПИЯ                              ║
echo ╚════════════════════════════════════════════════════════╝
echo.

set "BACKUP_DIR=%USERPROFILE%\Desktop\Trae_Backup_%date:~-4%%date:~3,2%%date:~0,2%_%time:~0,2%%time:~3,2%%time:~6,2%"
set "BACKUP_DIR=%BACKUP_DIR: =0%"

echo Создание резервной копии...
echo Путь: %BACKUP_DIR%
echo.

mkdir "%BACKUP_DIR%" >nul 2>&1

echo Копирование файлов...
xcopy "%TRAE_PATH%\machineid" "%BACKUP_DIR%\" /Y >nul 2>&1
xcopy "%TRAE_PATH%\User\globalStorage\storage.json" "%BACKUP_DIR%\" /Y >nul 2>&1
xcopy "%TRAE_PATH%\User\globalStorage\state.vscdb" "%BACKUP_DIR%\" /Y >nul 2>&1

echo Экспорт системного MachineGuid...
reg export "HKLM\SOFTWARE\Microsoft\Cryptography" "%BACKUP_DIR%\MachineGuid.reg" /y >nul 2>&1

echo.
echo [✓] Резервная копия создана!
echo Путь: %BACKUP_DIR%
echo.
pause
goto MENU

:: ============================================
:: ФУНКЦИЯ: Генерация UUID
:: ============================================
:GENERATE_UUID
setlocal enabledelayedexpansion
set "hex=0123456789abcdef"
set "uuid="
for /L %%i in (1,1,32) do (
    set /a "rand=!random! %% 16"
    for %%j in (!rand!) do set "uuid=!uuid!!hex:~%%j,1!"
)
set "uuid=%uuid:~0,8%-%uuid:~8,4%-%uuid:~12,4%-%uuid:~16,4%-%uuid:~20,12%"
endlocal & set "%~1=%uuid%"
goto :eof

:: ============================================
:: ФУНКЦИЯ: Очистка storage.json
:: ============================================
:CLEAN_STORAGE_JSON
set "STORAGE_JSON=%TRAE_PATH%\User\globalStorage\storage.json"
if not exist "%STORAGE_JSON%" (
    echo [!] storage.json не найден
    goto :eof
)

:: Создаём временный PowerShell скрипт для работы с JSON
set "PS_SCRIPT=%TEMP%\clean_storage.ps1"
(
echo $jsonPath = '%STORAGE_JSON%'
echo if ^(Test-Path $jsonPath^) {
echo     $json = Get-Content $jsonPath ^| ConvertFrom-Json
echo     $json.PSObject.Properties.Remove^('iCubeAuthInfo://icube.cloudide'^)
echo     $json.PSObject.Properties.Remove^('iCubeEntitlementInfo://icube.cloudide'^)
echo     $json.PSObject.Properties.Remove^('iCubeServerData://icube.cloudide'^)
echo     $json.PSObject.Properties.Remove^('iCubeAuthInfo://usertag'^)
echo     $json ^| ConvertTo-Json -Depth 10 ^| Set-Content $jsonPath
echo }
) > "%PS_SCRIPT%"

powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" >nul 2>&1
del "%PS_SCRIPT%" >nul 2>&1

echo [✓] storage.json очищен от данных авторизации
goto :eof

:: ============================================
:: ФУНКЦИЯ: Обновление telemetry ID
:: ============================================
:UPDATE_TELEMETRY_IDS
set "MACHINE_ID=%~1"
set "STORAGE_JSON=%TRAE_PATH%\User\globalStorage\storage.json"

if not exist "%STORAGE_JSON%" (
    echo [!] storage.json не найден
    goto :eof
)

:: Создаём PowerShell скрипт для обновления telemetry
set "PS_SCRIPT=%TEMP%\update_telemetry.ps1"
(
echo $jsonPath = '%STORAGE_JSON%'
echo $machineId = '%MACHINE_ID%'
echo if ^(Test-Path $jsonPath^) {
echo     $json = Get-Content $jsonPath ^| ConvertFrom-Json
echo     # Генерируем telemetry.machineId ^(MD5-подобный хеш^)
echo     $hash = $machineId.Replace^('-', ''^).Substring^(0, 32^)
echo     $json ^| Add-Member -NotePropertyName 'telemetry.machineId' -NotePropertyValue $hash -Force
echo     # Генерируем telemetry.sqmId ^(UUID в верхнем регистре с фигурными скобками^)
echo     $sqmId = "{$^([guid]::NewGuid^(^).ToString^(^).ToUpper^(^)^)}"
echo     $json ^| Add-Member -NotePropertyName 'telemetry.sqmId' -NotePropertyValue $sqmId -Force
echo     # Генерируем telemetry.devDeviceId ^(обычный UUID^)
echo     $devId = [guid]::NewGuid^(^).ToString^(^)
echo     $json ^| Add-Member -NotePropertyName 'telemetry.devDeviceId' -NotePropertyValue $devId -Force
echo     $json ^| ConvertTo-Json -Depth 10 ^| Set-Content $jsonPath
echo }
) > "%PS_SCRIPT%"

powershell -ExecutionPolicy Bypass -File "%PS_SCRIPT%" >nul 2>&1
del "%PS_SCRIPT%" >nul 2>&1

echo [✓] Telemetry ID обновлены
goto :eof

:: ============================================
:: ВЫХОД
:: ============================================
:END
cls
echo.
echo ╔════════════════════════════════════════════════════════╗
echo ║              GG               ║
echo ╚════════════════════════════════════════════════════════╝
echo.
timeout /t 2 /nobreak >nul
exit /b 0
