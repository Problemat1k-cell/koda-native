<div align="center">

<img src="docs/koda_banner.png" alt="KODA Music v5.7.0" width="100%" />

<br />
<br />

[![Version](https://img.shields.io/badge/version-v5.7.0-FFFFFF?style=for-the-badge&labelColor=0E0F12)](https://github.com/Problemat1k-cell/koda-native/releases/latest)
[![Flutter](https://img.shields.io/badge/Flutter-3.24+-02569B?style=for-the-badge&logo=flutter&logoColor=white&labelColor=0E0F12)](https://flutter.dev)
[![iOS](https://img.shields.io/badge/iOS-.ipa-FFFFFF?style=for-the-badge&logo=apple&logoColor=white&labelColor=0E0F12)](https://github.com/Problemat1k-cell/koda-native/releases/latest)
[![Android](https://img.shields.io/badge/Android-.apk-3DDC84?style=for-the-badge&logo=android&logoColor=white&labelColor=0E0F12)](https://github.com/Problemat1k-cell/koda-native/releases/latest)
[![Windows](https://img.shields.io/badge/Windows-.exe-0078D4?style=for-the-badge&logo=windows11&logoColor=white&labelColor=0E0F12)](https://github.com/Problemat1k-cell/koda-native/releases/latest)
[![Build](https://img.shields.io/github/actions/workflow/status/Problemat1k-cell/koda-native/build-native.yml?style=for-the-badge&label=CI%20Build&labelColor=0E0F12)](https://github.com/Problemat1k-cell/koda-native/actions)

<br />

**Нативный кроссплатформенный музыкальный клиент с акцентом на эстетику, нативную обработку звука (DSP), умные рекомендации по 6 площадкам и глубокую кастомизацию каждого экрана.**

[Скачать релиз](#-установка-готовых-сборок) · [Возможности](#-ключевые-возможности) · [Версия для Windows](#-десктопная-версия-для-windows) · [Сборка](#-сборка) · [История изменений](CHANGELOG.md)

</div>

---

## ✨ Ключевые возможности

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>🌊 Бесконечная Волна 4.0</h3>
      <ul>
        <li><b>6 источников в одном потоке:</b> SoundCloud v2, VK, YouTube Music, Яндекс Музыка, Deezer и Apple Music.</li>
        <li><b>Мульти-сид цепочки:</b> параллельный сбор похожих треков сразу от 4–5 разных артистов из лайков и дослушиваний.</li>
        <li><b>Жёсткий анти-повтор:</b> не более 1–2 треков одного исполнителя на очередь, защита от повторов подряд и фильтр мусора.</li>
        <li><b>Семантические «Оттенки вкуса»:</b> кластеры по реальному вайбу с мгновенным влиянием <code>Чаще / Реже / Нет</code> на живую очередь.</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>🎛️ Нативный Audio DSP (iOS / Android)</h3>
      <ul>
        <li><b>iOS <code>MTAudioProcessingTap</code>:</b> real-time 6-полосный Biquad EQ, стерео-реверб <code>0–100%</code> (4 comb + 2 allpass), 8D/16D панорама, мягкий лимитер и аналоговый <code>Varispeed</code>.</li>
        <li><b>Android AudioFX:</b> нативные <code>EnvironmentalReverb</code>, <code>Virtualizer</code>, <code>AndroidEqualizer</code> и независимый <code>pitch/speed</code>.</li>
        <li><b>Антиблюр оригиналов:</b> подбор чистых оригинальных версий без цензуры + 1-шаговый быстрый старт SoundCloud и префетч 2 треков вперёд.</li>
      </ul>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>🎨 Студийная кастомизация интерфейса</h3>
      <ul>
        <li><b>11 тем + независимый движок акцентов</b> (<code>Белый монохром</code> по умолчанию, <code>Адаптивный</code> и свой HSV/HEX-цвет) + конструктор <b>Главной</b> · <b>11 фонов</b> (<code>Трек</code>, <code>AMOLED</code>, <code>Нейтральная</code>, <code>Небо</code>, <code>Мята</code>, <code>Лаванда</code>, <code>Цветочная</code>, <code>Песочная</code>, <code>Аква</code>, <code>Закат</code>, <code>Графит</code>) в тёмном и светлом режимах.</li>
        <li><b>Бесшовный Liquid Glass Morph-док:</b> 4 стиля нижней панели с физическим сворачиванием без двоения, новыми монолитными иконками и опцией подписей.</li>
        <li><b>Кинематографичный текст песни:</b> плавный посимвольный перелив, 3 точки вступления, blur неактивных строк, сдвиг тайминга <code>±0.5с</code> и автоскрытие интерфейса через 3.5 сек.</li>
        <li><b>Кастомизация Профиля:</b> фон на всю страницу, 4 вида шапки, 8 цветов акцента, 6 шрифтов и 7 эффектов ника, Витрина до 3 карточек.</li>
      </ul>
    </td>
    <td width="50%" valign="top">
      <h3>📊 Открытия, Чарты и Сообщество</h3>
      <ul>
        <li><b>4-страничные свайпаемые Чарты:</b> <code>Треки · Артисты · Альбомы · Плейлисты</code> с переключателем <code>RU / GLOBAL</code>.</li>
        <li><b>Живая Главная:</b> 4 безграничных 120fps-визуализатора (<code>Матрица</code>, <code>Туманность</code>, <code>Шёлк</code>, <code>Сфера</code>), <code>Релизы</code>, <code>Похоже на...</code>, мультиплатформенные <code>Плейлисты</code> и <code>Нишевое</code>.</li>
        <li><b>Честная статистика:</b> засчитываются только реальные прослушивания от 25 секунд — ранние скипы не накручивают время.</li>
        <li><b>Реальное сообщество:</b> комнаты совместного прослушивания, общие чаты и список слушателей с настоящими аватарками.</li>
      </ul>
    </td>
  </tr>
</table>

---

## 💻 Десктопная версия для Windows

При ширине окна от `860px` KODA автоматически переключается в полноценный трёхколоночный режим **`KodaDesktopShell`**:

* **Левая панель:** логотип `KODA PC`, быстрая навигация, студийные разделы (`Вкус и волна`, `Статистика`, `Сообщество`), список плейлистов с созданием в один клик и карточка профиля.
* **Правая панель (`Очередь / Текст`):** мгновенный просмотр очереди и синхронизированного текста рядом с лентой без выхода со страницы.
* **Нижний плеер:** обложка, бегущая строка названия, значок площадки, транспорт, точный скраббер, `EQ / FX` и настоящий **ползунок громкости + Mute**.
* **Нативный Win32-патч (`scripts/patch_windows.py`):** тёмный системный заголовок окна Windows 10/11 (`DWMWA_USE_IMMERSIVE_DARK_MODE`), стартовый размер `1280×820` и защита от сжатия меньше `900×640`.

### Горячие клавиши на ПК

| Комбинация | Действие |
| :--- | :--- |
| `Space` | Пауза / Воспроизведение |
| `Ctrl` + `←` / `→` | Предыдущий / Следующий трек |
| `Ctrl` + `↑` / `↓` | Громкость `+8%` / `-8%` |
| `Ctrl` + `M` | Выключить / включить звук (Mute) |
| `Ctrl` + `L` | Добавить / убрать трек из «Избранного» |
| `Ctrl` + `K` или `Ctrl` + `F` | Перейти в Поиск |
| `Ctrl` + `1` / `2` / `3` / `4` | Вкладки: Эфир / Медиатека / Поиск / Профиль |

---

## 📦 Установка готовых сборок

Готовые артефакты для всех платформ публикуются в разделе [**Releases**](https://github.com/Problemat1k-cell/koda-native/releases/latest):

| Платформа | Файл | Установка |
| :--- | :--- | :--- |
| **iPhone / iPad** | `KODA-Native-iOS.ipa` | Установка через AltStore, SideStore, TrollStore или Scarlet |
| **Android** | `KODA-Native-Android.apk` | Прямая установка APK (Android 7.0+ / API 24+) |
| **Windows 10/11** | `KODA-Native-Windows.zip` | Распаковать архив и запустить `koda_native.exe` |

---

## 🗂️ Структура репозитория

```text
koda-native/
├── .github/
│   ├── workflows/build-native.yml   # Автосборка iOS (.ipa), Android (.apk) и Windows (.zip)
│   └── ISSUE_TEMPLATE/              # Шаблоны баг-репортов и идей
├── assets/
│   ├── fonts/                       # Вшитые гарнитуры KodaDisplay (5 весов) и KodaMono (3 веса)
│   ├── icon.png / icon.ico          # Иконки приложения для iOS / Android / Windows
│   └── logo_k_mask.png              # Оригинальная векторная маска логотипа KODA
├── docs/                            # Баннер и графика для README
├── lib/
│   ├── app/                         # Мобильный Morph-shell и десктопный KodaDesktopShell
│   ├── core/                        # 11 тем, SF-иконки, логотипы площадок, Marquee, 120fps визуализаторы
│   ├── data/                        # Модели, API-клиент, SoundCloud/YouTube, Волна 4.0, AudioEngine
│   ├── features/                    # Эфир, Поиск, Медиатека, Плеер, Лирика, Профиль, 11 подменю Настроек
│   └── state/                       # Единый KodaStore с облачной синхронизацией и кэшем
├── scripts/
│   ├── patch_ios.py                 # Нативный Swift MTAudioProcessingTap DSP + Varispeed + Lock Screen Like
│   ├── patch_android.py             # Kotlin AudioServiceActivity + EnvironmentalReverb + Virtualizer
│   └── patch_windows.py             # Win32 Dark Titlebar (dwmapi) + 1280×820 + min-size + Runner.rc
├── test/                            # Юнит-тесты Волны 4.0, моделей, пресетов и всех 11 палитр
└── codemagic.yaml                   # Резервная сборка iOS (.ipa) на Mac mini M2
```

---

## 🛠️ Сборка

### Через GitHub Actions (рекомендуется)
1. Перейдите в **Actions → Build KODA Native → Run workflow**.
2. Выберите `release_tag` (`v5.7.0`), `platform` (`all` / `ios` / `android` / `windows`) и `ios_runner` (`macos-15-intel`, `macos-15` или `macos-26`).
3. После завершения готовые файлы автоматически появятся в **Releases**.

### Через Codemagic (альтернатива для iOS)
В корне репозитория лежит готовый `codemagic.yaml` под `mac_mini_m2` — подключите репозиторий на `codemagic.io` и запустите workflow **KODA Native v5.7.0 iOS (.ipa)**.

### Локальная сборка (Windows)
```powershell
flutter create --org com.koda --project-name koda_native --platforms=windows .
python scripts/patch_windows.py
flutter pub get
Copy-Item "assets/icon.ico" "windows/runner/resources/app_icon.ico" -Force
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter build windows --release
```
