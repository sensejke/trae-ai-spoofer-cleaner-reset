# Trae AI Spoofer Cleaner Reset

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Windows](https://img.shields.io/badge/Platform-Windows-blue.svg)](https://www.microsoft.com/windows)
[![Version](https://img.shields.io/badge/Version-2.0-green.svg)](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset)
[![GitHub stars](https://img.shields.io/github/stars/sensejke/trae-ai-spoofer-cleaner-reset?style=social)](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset/stargazers)
[![GitHub forks](https://img.shields.io/github/forks/sensejke/trae-ai-spoofer-cleaner-reset?style=social)](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset/network/members)

> Консольный инструмент для полной очистки сессий и идентификаторов Trae IDE

---

## Что это?

Простой скрипт для полной очистки Trae IDE — возвращает его в состояние "как после установки". Меняет Machine ID, очищает сессии, кэш и генерирует новые идентификаторы.

---

## Быстрый старт

### Batch версия (проще)
```cmd
Правой кнопкой на trae-cleaner.bat → "Запуск от имени администратора"
```

### PowerShell версия (больше функций)
```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\trae-cleaner.ps1
```

---

## Функции

| Опция | Описание |
|-------|----------|
| **1. Полная очистка** | Меняет Machine ID + системный GUID + очищает всё |
| **2. Только сессии** | Удаляет историю и временные данные |
| **3. Только Machine ID** | Меняет идентификатор (файл и/или реестр) |
| **4. Только кэш** | Очищает IndexedDB, Local Storage, Cookies |
| **5. Показать Machine ID** | Текущий ID из файла Trae |
| **6. Показать системный GUID** | Текущий GUID из реестра Windows |
| **7. Резервная копия** | Сохраняет важные файлы на рабочий стол |

---

## Что изменяется

### Файлы
```
%APPDATA%\Trae\
├── machineid                    <- Новый UUID
├── User\globalStorage\
│   ├── storage.json             <- Очищается от auth данных
│   ├── state.vscdb              <- Удаляется
│   └── state.vscdb.backup       <- Удаляется
├── Local State                  <- Удаляется
├── IndexedDB\                   <- Удаляется
├── Local Storage\               <- Удаляется
├── Session Storage\             <- Удаляется
└── Network\Cookies              <- Удаляется
```

### Реестр Windows
```
HKLM\SOFTWARE\Microsoft\Cryptography\MachineGuid <- Новый UUID
```

---

## Предупреждения

**Изменение системного MachineGuid может:**
- Нарушить активацию Windows
- Сломать лицензии других программ (Office, Adobe)
- Вызвать проблемы с обновлениями

**После использования:**
- Потребуется повторный вход в Trae IDE
- История работы будет удалена
- **Рекомендуется перезагрузить компьютер**

---

## Решение проблем

<details>
<summary><b>Требуются права администратора</b></summary>

```
ПКМ на файл → "Запуск от имени администратора"
```
</details>

<details>
<summary><b>Папка Trae IDE не найдена</b></summary>

Измените путь в скрипте:
```batch
set "TRAE_PATH=C:\Ваш\Путь\К\Trae"
```
</details>

<details>
<summary><b>PowerShell: выполнение сценариев отключено</b></summary>

```powershell
Set-ExecutionPolicy Bypass -Scope Process -Force
.\trae-cleaner.ps1
```
</details>

<details>
<summary><b>Системный GUID не изменился</b></summary>

- Запустите от администратора
- Временно отключите антивирус
</details>

---

## Сравнение версий

| Функция | Batch | PowerShell |
|---------|:-----:|:----------:|
| Полная очистка | Да | Да |
| Изменение системного GUID | Да | Да |
| Резервная копия | Да | Да |
| Информация о системе | Нет | Да |
| Работает без настройки | Да | Нет |

---

## Системные требования

- Windows 7 / 8 / 10 / 11
- Права администратора
- PowerShell 5.1+ (для .ps1 версии)

---

## Установка

```bash
git clone https://github.com/sensejke/trae-ai-spoofer-cleaner-reset.git
cd trae-ai-spoofer-cleaner-reset
# Запустить от администратора
```

Или скачайте напрямую:
- [Batch версия (trae-cleaner.bat)](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset/raw/main/trae-cleaner.bat)
- [PowerShell версия (trae-cleaner.ps1)](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset/raw/main/trae-cleaner.ps1)

---

## Лицензия

MIT License — используйте свободно, но на свой риск.

---

## Дисклеймер

**Используйте на свой риск!**

Может нарушать ToS Trae IDE, привести к блокировке аккаунта, нарушить активацию Windows или сломать лицензии других программ. Автор не несёт ответственности за последствия.

Рекомендуется только для тестирования и обучения. Всегда делайте резервную копию!

---

<div align="center">

**Версия 2.0** | **2026-02-02** | **Стабильная**

[⭐ Star](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset) | [🐛 Issues](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset/issues) | [📥 Download](https://github.com/sensejke/trae-ai-spoofer-cleaner-reset/releases)

</div>
