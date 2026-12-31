# NEON DRIVE: TOKYO / AURELIA – részletes fejlesztési master prompt

## 1. Küldetés és munkamódszer

Dolgozz egy önálló, Windows alatt futó, 3D autós játék fejlesztőcsapatának szemléletével. Az elsődleges cél egy élvezetes, jól irányítható és látványos tokiói vezetési élmény. A meglévő Godot projektet fejleszd tovább. A játék neve NEON DRIVE: TOKYO, a jelenlegi saját sportkocsi neve AURELIA. A forrás, a modellek, az exportbeállítások és a dokumentáció maradjanak együtt, hogy a következő fejlesztő ugyanabból a projektből tudjon dolgozni.

Először járd be a projektet, olvasd el a futtatási útmutatót, ellenőrizd a motor verzióját és az elérhető exportálási lehetőségeket. Nézd meg a tényleges játék képkockáját, próbáld ki az irányítást, és jegyezd fel a legsúlyosabb hibákat. A változtatásokat kis, ellenőrizhető lépésekben végezd. A minőséget a futó játék alapján ítéld meg. Egy render vagy egy szerkesztőben megnyitott modell önmagában kevés a játszhatóság igazolásához.

Őrizd meg a működő funkciókat és a felhasználó meglévő projektjeit. Új kiadáshoz használj új verziót, külön ágat és új címkét. Dokumentáld a változásokat, a teszteket és az ismert korlátokat. Ha egy funkció több fejlesztési szakaszt igényel, készíts először használható, ellenőrizhető változatot, és írd le pontosan a hátralévő munkát.

## 2. Célélmény és vizuális irány

A játékos naplementés japán városrészben vezessen, ahol az utak, az épületek és a jármű arányai hihetőek. A látvány legyen filmszerű és tiszta. A világítás meleg napfényt, hűvös égboltot, olvasható árnyékokat és mérsékelt városi ködöt használjon. A neonok és üzletportálok éjjel legyenek hangsúlyosak. Nappal a természetes fény, az anyagok és a város sziluettje adja a hangulatot.

A világ legyen változatos. A főút szélesebb és jól belátható, az oldalutca szűkebb, a torony pedig messziről felismerhető tájékozódási pont. Az üzleteknek legyenek kirakatai, tetőiknek gépészeti elemei, a járdáknak szegélyei és utcabútorai. A részleteket az út széléről is lehessen érzékelni. Kerüld a teljes városra egyformán ráismételt mintázatot.

Minden napszakban ellenőrizd a kontrasztot. A sötét autó maradjon látható, a fehér fényezés ne égjen ki, a piros és sárga festék pedig őrizze meg a színét. Az éjszakai fények ne vakítsanak. Az égbolt színe, a köd, a nap iránya és a megvilágítás színhőmérséklete összefüggően változzon.

## 3. Városépítés és útvonalak

Tartsd meg a bejárható úthálózatot és a stabil világkoordinátákat. A városblokkok körül maradjon elegendő hely a vezetésre, a forgalomra és a kamerára. Az épületek ne lógjanak az útba. A nagyobb látványosságok kijelölt blokkokba kerüljenek, és a játék ütközési rendszere ezekkel is legyen összhangban.

Építs különböző magasságú házakat tetőfelépítményekkel, mellvédekkel és szellőzőkkel. A földszinten legyenek kirakatok, árnyékolók és saját feliratok. A kereszteződésekben jelenjenek meg gyalogátkelők, sávjelzések és jól látható szegélyek. Az utcaképet egészítsék ki fák, oszlopok, lámpák és korlátok. A részleteket lehetőség szerint példányosított geometriával rajzold.

Az útvonalak legyenek ténylegesen végigjárhatók. Teszteld a fordulókat nagyobb sebességgel is. A pályakapuk ne álljanak épületben, ne takarják el az utat, és ne legyenek fizikai akadályok. Minden kijelölt útvonalhoz tartozzon indulási pont, ellenőrzőpont-sorrend és cél.

## 4. Útfelület és időjárás

Az aszfalt használjon világkoordinátákból számolt, több léptékű mintázatot. Közelről látszódjon az apró szemcsézettség, távolról finomodjon a részlet. A javítások és repedések ne alkossanak feltűnően ismétlődő rácsot. A nedves területek legyenek simábbak, de maradjon érzékelhető különbség a száraz és a vizes aszfalt között.

Az eső bekapcsolásakor változzon az út anyaga, a környezet megvilágítása, a csapadék és a tapadás. A csapadék ne takarja el a látómezőt vagy a kezelőfelületet. A beállítás legyen menthető. A játék minden minőségi szinten maradjon használható. Vizsgáld meg külön a száraz és a nedves úton végrehajtott kanyarodást.

## 5. AURELIA – karosszéria és arányok

Használd a meglévő saját 3D modellt és annak különálló alkatrészeit. A karosszéria maradjon egységes, sportos kupé. Tartsd meg a tengelytávot, a kerékátmérőt, a kerékjárati íveket, az utastér helyét és a lökhárítók arányait. A változatok ugyanazt a járműarchitektúrát használják. A modell helyi előreiránya és méretaránya legyen dokumentált.

A felületeken jelenjenek meg finom törésvonalak és rendezett panelhézagok. A motorháztető, az ajtó, a sárvédő és a csomagtér külön komponensként legyen szerkeszthető. A visszapillantó tükröknek legyen rögzítésük és tükörfelületük. A légbeömlők, a splitter, az oldalszoknya és a diffúzor kövesse a karosszéria vonalait.

Ellenőrizd a modellt elölről, oldalról, hátulról és háromnegyedes nézetből. A kerekek ne lebegjenek, és ne vágjanak át feltűnően a sárvédőn. Az alkatrészek ne lebegjenek a karosszéria mellett. Az összes megjeleníthető spoiler- és kerékváltozatot külön vizsgáld meg.

## 6. Anyagok és tükröződések

A festék legyen fizikailag alapú anyag, állítható fémességgel és érdességgel. A metálfényezés kapjon tiszta, életszerű csillanásokat. Az érdesség változtatása legyen látható a karosszérián. A matt fekete változatnál maradjanak olvashatók a formák. A gyöngyházfehér festék őrizze meg a részleteket erős fényben is.

Az üveg legyen enyhén színezett, látható belső térrel. A sötétítés ne tüntesse el teljesen a kabint. Használj külön anyagot a gumira, a fémre, a féktárcsára, a féknyeregre, a lámpaburára, a műanyagra és a karbonra. A karbon mintázata kövesse az alkatrész méretét. Kerüld a túl erős, minden felületet tükörként kezelő beállításokat.

Nézd meg a festéket napfényben, árnyékban és éjjel. A tükröződések minőségét a grafikai presetekhez igazítsd. Ha egy eszköz vagy renderelési mód nem támogat bizonyos effekteket, legyen működő egyszerűsített változat és egyértelmű dokumentáció.

## 7. Lámpák és jelzések

Külön kezeld a nappali menetfényt, a kapcsolható fényszórót, a féklámpát, a tolatólámpát és az irányjelzőket. A féklámpa fényereje fékezéskor nőjön meg. A tolatófény csak tényleges hátramenetnél működjön. A bal és jobb irányjelző egymástól függetlenül legyen kapcsolható.

A fényszóró a világot is világítsa meg. A fénykúp iránya kövesse az autót, és ne legyen indokolatlanul erős nappal. A lámpák viselkedését teszteld álló és mozgó járművel, száraz és esős időben. A villogás időzítése legyen következetes.

## 8. Kerekek, fékek és belső tér

Használj külön kerékforgást és elsőkerék-kormányzást. A felnik legyenek jól felismerhetőek, a küllők, agyak és féknyergek elkülöníthetők. A gumi forgása egyezzen a haladás irányával és sebességével. A kerék átmérője és a talajérintkezés maradjon következetes minden vizuális változatban.

A kabin tartalmazzon két ülést, műszerfalat, kormányt, középkonzolt és kijelzőket. A részleteket a játékos szemmagasságából is ellenőrizd. Az ülésbetétek, az övek és a varrások adjanak kontrasztot. A belső kamerából ne lehessen a karosszéria vagy az ülés mögé látni. Ha valamelyik belső elem csak dekoráció, azt a dokumentációban jelöld.

## 9. Vezetési modell

Építs stabil, élvezetes vezetést. A gyorsulás, a lassulás, a légellenállás és a kormányzás függjön a sebességtől. A kormányállás fokozatosan változzon. Nagy sebességnél a kanyarodást korlátozza az elérhető tapadás. Az eső csökkentse a tapadást, a kézifék pedig tegye lehetővé az irányítható csúszást.

A billentyűzeten az A balra, a D jobbra kormányozzon. A W gyorsítson, az S fékezzen és kis sebességnél tolasson. A szóköz legyen kézifék. A Shift használható gyorsítási rásegítésre. A kormányzást mindkét irányban, előre és hátramenetben is ellenőrizd. A gombok ne változzanak meg észrevétlenül egy új verzióban.

Az épületek és a forgalom ütközése legyen kiszámítható. Ne lehessen egyetlen képkocka alatt áthaladni egy nagy akadályon. A játékos visszaállíthassa az autót, ha elakad. Az időmérőben a visszaállításnak legyen egyértelmű időbüntetése. A kamera kövesse az autót simán, kerülje az épületeket, és ne rántsa el a nézetet apró ütközéseknél.

## 10. Garázs és testreszabás

A garázsban legyenek előre beállított fényezések, valamint külön fémesség- és érdességszabályzók. A módosítás azonnal jelenjen meg a modellen. Legyen választható kerékminta, spoiler, aerodinamikai csomag, üvegsötétítés és hasmagasság. A teljesítményfokozatok ténylegesen módosítsák a vezetést.

Minden beállításnak legyen értelmes tartománya. A csúszkák mutassák az aktuális értéket. A játék mentse a választást a felhasználó saját adatmappájába, és következő induláskor töltse vissza. A régebbi konfigurációk hiányzó mezői kapjanak biztonságos alapértéket. A menü legyen billentyűzettel és egérrel használható.

## 11. Játékmenet és fejlődés

A szabad vezetés induljon azonnal. Legyen külön időmérő útvonal, látható kapukkal és sorrendben teljesítendő ellenőrzőpontokkal. A HUD mutassa a következő kapu távolságát, irányát, az eltelt időt és az aktuális szakaszt. A célban jelenjen meg a végidő és a személyes rekord. Az új futam egyértelműen indítható legyen.

A későbbi fejlesztési szakaszban adj hozzá driftpontozást, változatos versenyeket és történeti küldetéseket. A jutalmakat csak ténylegesen teljesített feltételek után írd jóvá. A gazdaság, az autóvásárlás és a fejlődés legyen menthető. A történeti karakterek kapjanak saját célokat, következetes párbeszédeket és visszatérő szerepet.

Az online mód csak akkor jelenjen meg elérhetőként, ha a hálózati kapcsolat, az állapotszinkronizálás és a hibakezelés valóban működik. Külön teszteld a megszakadó kapcsolatot és a több játékos közötti ütközéseket. A még tervezett módok ne foglaljanak el működőnek látszó gombokat.

## 12. Felület és olvashatóság

A HUD legyen visszafogott, de azonnal olvasható. A sebesség, a fordulatszám, a fokozat és az időmérő eltérő vizuális súlyt kapjon. A kezelőszervek rövid súgója férjen el kisebb ablakban is. A háttér színétől függetlenül maradjon jó a kontraszt.

A menükben használj egységes színeket, térközöket és címeket. A kiválasztott lap és a fókuszált vezérlő legyen felismerhető. A görgethető tartalom ne lógjon ki az ablakból. A menü megnyitásakor álljon meg a verseny ideje, és a játékos ne gyorsítson tovább véletlenül. A bezárás után folytatódjon a vezetés.

## 13. Kamera és bemutatás

Legyen követő, belső és külső bemutató kamera. A követő kamera adjon jó rálátást az útra és az autó oldalára. A látószög mérsékelten változhat sebességgel. A kamera ne kerüljön falba vagy másik autóba. A váltás legyen kiszámítható, és a játékos bármikor visszatérhessen a vezetéshez.

A bemutató képek a tényleges futó játékból készüljenek. Ellenőrizd a naplementés, nappali és éjszakai jelenetet. A képeken látszódjon a karosszéria, a kerekek, a környezet és a világítás. A külön offline renderelt képeket jelöld külön. A kiadási leírásban szerepeljen a kép eredete.

## 14. Hang és visszajelzés

A motorhang kövesse a fordulatszámot és a terhelést. A gyorsítás és a gázelvétel legyen hallhatóan különböző. Később adj hozzá turbóhangot, gumisúrlódást, esőt és városi háttérhangot. Az egyszerű szintézis maradjon kis erőforrásigényű és ne legyen túl hangos.

A hangeffektekhez használj saját vagy megfelelően licencelt forrásokat. A hangokhoz tartozó licenceket dokumentáld. A hangerő legyen állítható, és némításkor is maradjon stabil a játék. Az audiofeldolgozás ne blokkolja a fizikai léptetést.

## 15. Grafikai minőségi szintek

Készíts Low, Medium, High és Ultra beállítást. A felbontásskálázás, az élsimítás, az árnyékok, a képernyőtérbeli effektek és a tükröződések költsége igazodjon a választott szinthez. A Low mód is mutassa az összes szükséges útjelzést, autót és ellenőrzőpontot.

Mérd a képkockaidőt több városrészen, forgalommal és esőben is. Figyeld a CPU- és GPU-terhelést, a memóriahasználatot és a betöltési időt. A város ismétlődő elemeinél használj példányosítást és távolságfüggő részletességet. A teljesítménycélokat a ténylegesen tesztelt géppel együtt dokumentáld.

## 16. Projektstruktúra és mentés

Tartsd külön a világépítést, a járműlogikát, a forgalmat, a versenyeket, az időjárást és a felületet. A közös konstansokat nevezd el egyértelműen. Kerüld a rejtett függőségeket. Az új modulokhoz írj rövid használati leírást és adj egy ellenőrizhető példát.

A mentés verziózható konfigurációt használjon. Ellenőrizd a betöltött értékek típusát és tartományát. Hiányzó vagy hibás mentés esetén induljon el alapbeállításokkal a játék. A rekordokat csak befejezett futam után mentsd. A mentési helyet és a visszaállítás módját írd le a README fájlban.

## 17. Tesztelés és elfogadási feltételek

Futtass automatikus fej nélküli tesztet a projekt betöltésére, a gyorsításra, a négy kerék meglétére, a kormányzás irányára, a garázs módosításaira és a grafikai presetekre. A teszt hibánál nem nulla kilépési kódot adjon. A versenyteszt járja végig az összes kaput és ellenőrizze a célba érkezést.

Futtass valódi grafikus tesztet is. Nézd meg a shaderfordítási hibákat, a fényeket, a képernyőképet és a menük méretét. Próbáld ki a kamera váltását, az esőt, a fényszórót és az irányjelzőket. Ellenőrizd, hogy a mentett beállítások újraindítás után megmaradnak.

Exportálj Windows x64 futtatható fájlt a megfelelő Godot export template használatával. A buildet indítsd el külön folyamatként, futtasd le rajta a füsttesztet, majd ellenőrizd a fájl méretét és ellenőrzőösszegét. Egy elkészült exportparancs önmagában nem igazolja a működő játékot.

## 18. Kiadás és dokumentáció

Az új kiadás forrását külön ágra töltsd fel. A meglévő kiadásokhoz és a felhasználó más projektjeihez ne nyúlj. A kiadáshoz csatold a tényleges Windows EXE-t, a forráscsomagot és a változásnaplót. A verziószám legyen egységes a projektben, a fájlnevekben és a kiadási leírásban.

Ellenőrizd a kiadás nyilvános oldalán, hogy az EXE valóban szerepel az Assets listában. A GitHub által automatikusan készített forrásarchívumok nem helyettesítik a futtatható fájlt. Adj működő közvetlen kiadási hivatkozást és rövid indítási útmutatót.

A külön weboldal a GitHub Releases adataiból dolgozzon. Ha nincs elérhető Windows build, jelenítsen meg megfelelő állapotot. Ne mutass nem létező verziót, letöltési méretet vagy funkciót. Dokumentáld a forrás buildelését, az export template telepítését és az új kiadás folyamatát.

## 19. Ütemezés és prioritás

Elsőként legyen stabil a vezetés, a mentés, a kamera és a Windows export. Ezután javítsd a város sziluettjét, az útfelületet, az anyagokat és az időjárást. A következő szakaszban bővítsd a versenyeket, a garázst és a forgalmat. A történeti tartalom és a hálózati mód külön tesztelhető mérföldkövet kapjon.

Minden szakasz végén sorold fel a megvalósított elemeket, a lefuttatott teszteket és a nyitott feladatokat. Ha egy látványjavítás túl nagy teljesítményköltséggel jár, készíts mérhető, alacsonyabb költségű változatot. A játékos által ténylegesen használható eredmény élvezzen elsőbbséget.

## 20. Végső ellenőrzőlista

- A játék elindul a kiadott Windows EXE-ből.
- Az A balra, a D jobbra kormányoz, és a kerekek megfelelően fordulnak.
- A szabad vezetés, a fékezés, a kézifék és a visszaállítás működik.
- Az időmérő kapui sorrendben teljesíthetők, a rekord menthető.
- A festék, a kerék, a spoiler és a grafikai minőség módosítható.
- A nappal, a naplemente, az éjszaka és az eső láthatóan különbözik.
- A kamera nem hatol át a közeli épületeken a tesztelt útvonalon.
- A forráscsomag tartalmazza a modelleket, a shadereket és a licenceket.
- A kiadás Assets listájában megtalálható a tényleges futtatható fájl.
- A dokumentáció világosan jelzi a prototípus korlátait és a következő lépéseket.
