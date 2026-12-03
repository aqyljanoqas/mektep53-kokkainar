# №53 мектеп — мобильді қосымша

Бердібек Соқпақбаев атындағы №53 орта мектептің Android қосымшасы: қоңырау кестесі, қоңырауға дейінгі уақыт, хабарландырулар, мерекелер, басты экранға виджет.

- **Жүктеу беті:** https://aqyljanoqas.github.io/mektep53-kokkainar/
- **Соңғы APK:** https://github.com/aqyljanoqas/mektep53-kokkainar/releases/latest

## Құрылымы

| Папка | Не бар |
|---|---|
| `app/` | Flutter қосымшасы (`lib/` — код, `test/` — тесттер, `android/` — виджет пен баптаулар) |
| `docs/` | GitHub Pages: жүктеу беті, құпиялылық саясаты, `data.json` (кесте — IT-бот жаңартады) |
| `.github/workflows/app.yml` | `app/` өзгерсе: тесттер → APK → Releases |

`docs/data.json` файлын қолмен өзгертпеңіз — оны мектеп компьютеріндегі IT-бот «📺 Экран» мәзірінен жаңартады.

## Қолтаңба кілті (Secrets)

Жаңартулар ескі нұсқаның үстіне орнатылуы үшін әр APK бір кілтпен қол қойылады. Repository → Settings → Secrets and variables → Actions:

`KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`

Кілт файлын (`.jks`) жоғалтпаңыз — Play Market-ке шығарғанда да керек.
