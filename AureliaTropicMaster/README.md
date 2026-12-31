# AURELIA / Coral Bay

Szerkeszthető, tíz szakaszra bontott Blender-jelenet és filmszerű autós animáció. A projekt a korábbi AURELIA saját autómodelljét használja. A trópusi város önálló, procedurálisan épített környezet.

## Fájlok

- `AURELIA_TROPIC_MASTER.blend` – a teljes szerkeszthető jelenet, kamerák, animációk, anyagok és világítás.
- `build_master.py` – a jelenetet újraépítő Blender Python-szkript.
- `assets/AURELIA_STUDIO.blend` – az eredeti autómodell az újraépítéshez.
- `render_delivery.py` – 4K hőskép, egész és fél képkockák renderelése.
- `encode_video.py` – a képkockák H.264 MP4-videóvá alakítása.
- `validate_master.py` – a projekt szerkezeti ellenőrzése.
- `renders/HERO_4K.png` – 3840 × 2160 képpontos Cycles-render.
- `renders/AURELIA_CINEMATIC.mp4` – a kész, 1280 × 720, 24 fps filmszekvencia.
- `renders/JUMP_1080P.png`, `PURSUIT_1080P.png`, `IMPACT_1080P.png`, `CITY_1080P.png` és `AIR_UNIT_1080P.png` – külön jelenetképek.

## Megnyitás

Blender 5.2-ben nyisd meg a master .blend fájlt. A Timeline 1–120. képkockája 12 fps mellett tíz másodperc. A kameraváltásokat az idővonal jelölői vezérlik. A Render > Render Image paranccsal az aktuális kamera képe renderelhető. A Cycles GPU/OptiX használatához a Preferences > System alatt válassz támogatott eszközt. Ha nincs megfelelő GPU, a Render Properties alatt válaszd a CPU-t.

## Újraépítés és renderelés

Az alábbi parancsokban a `blender` a telepített Blender futtatható fájlja. A parancsokat a projekt mappájában futtasd.

```text
blender -b -t 8 --python-exit-code 1 --python build_master.py
blender -b AURELIA_TROPIC_MASTER.blend -t 8 --python-exit-code 1 --python validate_master.py
blender -b AURELIA_TROPIC_MASTER.blend -t 8 --python-exit-code 1 --python render_delivery.py -- hero
blender -b AURELIA_TROPIC_MASTER.blend -t 8 --python-exit-code 1 --python render_delivery.py -- sequence 1 120
blender -b AURELIA_TROPIC_MASTER.blend -t 8 --python-exit-code 1 --python render_delivery.py -- half
blender -b -t 8 --python-exit-code 1 --python encode_video.py
blender -b AURELIA_TROPIC_MASTER.blend -t 8 --python-exit-code 1 --python render_delivery.py -- stills
```

A renderelő a meglévő képkockákat átugorja, így egy megszakadt sorozat folytatható. A félképkockák valódi köztes animációs időpontokból készülnek. A videó kódolása a Blender FFmpeg támogatását használja. A videó néma.

## A tíz szakasz

1. **Kitbashing** – különálló karosszériaelemek, aerodinamikai elemek, felnik, gumik, fékek, üvegezés, belső tér és világítóelemek az eredeti AURELIA modellből. Az autóhoz mozgásgyökér és kerékpivotok tartoznak.
2. **Clearcoat** – narancs metálfényezés külön lakkréteggel, finom érdesség- és normálváltozással. A karosszéria, üveg, gumi, karbon és fém külön anyagokat kap.
3. **Traffic paths** – példányosított taxi, SUV, furgon és busz, időzített sávmozgással, forgó kerékdíszekkel és lassítási profillal.
4. **Looks good** – többszintes homlokzatok, erkélyek, üzletek, part menti sétány, részletes pálmák, útburkolati jelek, lámpák és vízfelület.
5. **Golden hour** – irányított meleg napfény, procedurális égbolt és felhőzet, napkorong, távoli páraréteg és kiegészítő fények.
6. **Puddle mask** – világkoordinátás, több léptékű zajjal kevert aszfalt és vízfelület, valódi Cycles-tükröződések és kerékpermet.
7. **Police chase** – rendőrfestés, váltakozó fényhíd és fényforrások, valamint animált, forgó rotorú helikopter.
8. **Crash rig** – külön deformálható rendőrautó-ütköző, időzített ütközés, elmozduló másik autó, ballisztikus ugrás és rövid landolási mozgás.
9. **Particles** – animált vízcseppek, ütközési szikrák, törmelék, áttetsző füst és finom környezeti részecskék.
10. **Slow motion** – öt kamerabeállítás, időben lassított ugrás, követőkamerák és záró hőskép.

## Korlátok

Ez egy offline renderelésre kész, szerkeszthető filmes jelenet. A város és az autók saját procedurális vagy korábbi projektből származó geometriák. A forgalom, a sérülés, a helikopter és az ütközés koreografált animáció. A jelenet nem tartalmaz teljes merevtestes törés-, futómű- vagy autonóm forgalomszimulációt. A jelzőlámpák látványelemek, a forgalom lassítása időzített. A kamerák között filmes vágások vannak. A projekt Blender/Cycles, nem Unreal Engine 5 játék vagy futtatható játékbuild.
