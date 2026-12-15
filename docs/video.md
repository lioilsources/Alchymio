# Gameplay videa (YouTube, Shorts, TikTok)

Natáčí MacBook na iOS simulátoru. Test `app/integration_test/video_tour_test.dart` odehraje
hru skutečnými ťuknutími (bílé kolečko ukazuje prst): Sopka, Barvy plamene, Lexikon kouzel
a první solivar ve Fabrice.

```
bin/record_video.py            # výchozí simulátor „iPhone 18 Pro Max“, jinak jméno/UDID jako argument
bin/cut_video.py
```

`record_video.py` přepne simulátor do češtiny, smaže appku (čistá instalace), spustí test
a nahrává obrazovku mezi řádky `VIDEO_START` a `VIDEO_END`. Časy značek a titulků jdou do
`run/video/timeline.tsv`.

`cut_video.py` (Pillow + ffmpeg) z `run/video/raw.mov` udělá do `run/video/out/`:

| Soubor | Formát | Obsah |
|---|---|---|
| `youtube.mp4` | 1920 × 1080, 30 fps | celá prohlídka, titulky v pruhu pod hrou |
| `short_sopka.mp4` | 1080 × 1920 | Sopka |
| `short_plameny.mp4` | 1080 × 1920 | Barvy plamene |
| `short_lexikon.mp4` | 1080 × 1920 | Lexikon kouzel |
| `short_fabrika.mp4` | 1080 × 1920 | Sůl z mořské vody |

Svislé klipy (Shorts, TikTok, Reels) mají hru uprostřed na rozmazaném pozadí, nadpis
nahoře a titulky pod hrou. Titulky jsou v písmu hry (Baloo 2).

- Zvuk `simctl recordVideo` nenahrává: videa jsou němá, hudbu přidá platforma.
- Titulky a nadpisy jsou česky v testu a v `bin/cut_video.py`.
- Nic se nepublikuje bez schválení v promo botovi.
