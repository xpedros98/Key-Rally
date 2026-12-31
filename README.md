# Joc Rally

*[Read it in English](README.en.md)*

Un joc de taulell per equips per jugar a classe, fet amb Flutter. El mestre
obre una sala, els alumnes hi entren des del seu ordinador i trien
personatge, i quan el mestre dona la sortida es formen dos equips a l'atzar.
Cada ronda és un minijoc (mecanografia, càlcul, memòria, reflexos...) que
cadascú juga a la seva pantalla; l'equip que treu més bona mitjana avança
la casella que s'hi jugava. Guanya el primer equip que arriba a la meta;
una partida sol tenir uns 30 minijocs curts i durar una mica més d'una hora.

El joc s'obre en català. El botó de la bandera canvia l'idioma:
Català → Español → English.

## Contingut

- [Com es juga una partida](#com-es-juga-una-partida)
- [La pàgina del mestre](#la-pàgina-del-mestre)
- [El taulell](#el-taulell)
- [Els minijocs](#els-minijocs)
- [Com s'executa i es publica](#com-sexecuta-i-es-publica)
- [Supabase](#supabase)
- [Canviar el joc](#canviar-el-joc)
- [On és cada cosa](#on-és-cada-cosa)

## Com es juga una partida

1. **El mestre** obre `https://<usuari>.github.io/<repositori>/admin`, hi
   posa la clau i veu l'adreça que han d'obrir els alumnes.
2. **Els alumnes** obren `https://<usuari>.github.io/<repositori>/`,
   escriuen el nom, diuen **quants anys tenen**, trien personatge, vehicle
   i color i premen **Entra!**. Es queden a la sala d'espera, on veuen qui
   més hi ha i, mentrestant, fan saltar un dinosaure astronauta per la
   lluna amb la barra d'espai.
3. El mestre prem **Comença la partida**. El nivell surt de l'edat de
   cada alumne; a baix de tot, el mestre pot fixar el dels jocs que es
   juguen plegats (9 o 13 anys).
4. Surten **dos equips** fets a l'atzar, tan igualats com es pugui. El
   mestre els pot tornar a barrejar.
5. El taulell dona la benvinguda i mostra la tecla Enter: quan tothom l'ha
   premuda (o hi ha clicat), comença la partida. El mestre la pot començar
   igualment.
6. Un **minijoc d'obertura** curt, d'un minut com a molt, decideix quin
   equip tira primer.
7. A cada ronda **un equip tira el dau** (un equip cada vegada) i avança
   fins a una casella: es juga **el minijoc d'aquella casella**. Qui el
   guanya es queda la casella.
8. Guanya el primer equip que arriba a la **META** amb el número exacte i
   hi guanya el minijoc. Si s'acaben les rondes abans, guanya l'equip que
   va al davant. Al final es mostren els millors jugadors.

A partir del pas 5 **la partida avança sola**: els resultats, el taulell,
les instruccions i els minijocs passen pel seu compte, i el dau es tira sol
si algú triga massa. El mestre només dona la sortida; el botó gros continua
allà per si vol anar més de pressa o acabar un minijoc abans d'hora. Qui
arriba tard entra a l'equip que té menys jugadors; qui marxa continua al
seu equip, marcat com a absent.

## La pàgina del mestre

És la mateixa pàgina dels alumnes, a l'adreça `/admin`, amb una barra de
control a baix. El mestre **també hi pot jugar**: escriu el nom i tria
personatge com tothom, entra en un equip i surt a la classificació. Si només
vol dirigir, prem **Només dirigir la partida**.

- **Clau**: la pàgina demana la clau definida en compilar
  (`--dart-define=ADMIN_PIN=1234`, o la variable de repositori `ADMIN_PIN`).
  Sense clau definida, s'obre directament. És una clau senzilla perquè els
  alumnes no hi entrin, no una protecció forta.
- **Si la pàgina es recarrega** a mitja partida, la partida continua on era:
  es desa al navegador del mestre.
- **Nova partida** torna tothom a la sala d'espera.

## El taulell

Un camí de 40 planetes a l'espai, de la Terra (SORTIDA) fins a un sol
daurat (META), amb la galàxia que passa per darrere, uns planetes que es
balancegen a poc a poc i un astronauta que hi volta (i que contesta si el
cliquen). Cada equip hi surt sencer: tots els seus jugadors, petits, saltant
en fila d'un planeta a l'altre. Cada planeta té un minijoc. A cada ronda:

- tira el dau (de l'1 al 6) un jugador de l'equip a qui toca; els equips
  tiren un cop cadascun, i dins de cada equip tothom tira un cop abans que
  ningú repeteixi. Abans de tirar es veu quin minijoc portaria cada cara
  del dau, a sota del taulell i amb banderetes numerades sobre les pedres;
- l'equip avança fins a la casella que ha sortit i **es juga el minijoc
  d'aquella casella**;
- **qui guanya el minijoc es queda la casella**: si guanya l'equip que ha
  tirat, s'hi queda; si perd, torna on era i l'altre equip salta a la
  casella (si la té més endavant que la seva). Un empat és per a qui ha
  tirat;
- a la META només s'hi queda qui treu el **número exacte**: si el dau es
  passa, l'equip arriba a la META i torna enrere el que li sobra, i juga el
  minijoc de la casella on cau. Un cop a la META, encara cal guanyar-hi el
  minijoc;
- una casella on ja s'ha jugat rep un minijoc nou, de manera que no se'n
  repeteix cap mentre en quedin d'altres.

El número del dau es decideix a la pàgina del mestre. El mestre pot tirar
per algú, i el dau es tira sol al cap de 25 segons; qui perd el torn així en
té un altre més endavant. Si aquell jugador s'ha desconnectat, al cap de 4
segons tira un company d'equip. **Tothom tira almenys un cop**: el
joc no deixa posar menys rondes de les que calen, i n'afegeix si algú arriba
tard o perd el torn (qui en perd dos ja no s'espera). Les rondes es trien a la sala d'espera, de 2 a
40 (30 per defecte, una mica més d'una hora). Cadascuna és un minijoc, i a
la META només s'hi pot arribar a l'última.

La puntuació d'un equip a cada minijoc és la **mitjana** dels seus
jugadors, de manera que tenir un jugador més no dona avantatge.

## Els minijocs

A cada ronda, la casella on s'atura l'equip decideix el minijoc, de manera
que cada partida en juga uns de diferents i en un ordre diferent, sense
repetir-ne mentre en quedin d'altres. Amb 35 rondes o més surten tots; en una
partida més curta, els que no han sortit passen davant a la següent. La
majoria es juguen amb el teclat i uns quants amb el ratolí.

Tots tenen **dos nivells**, fàcil i difícil. Als que cadascú juga a la seva
pantalla, cada alumne juga al nivell de la seva edat: fàcil fins als 10
anys, difícil a partir dels 11 (`easyUpTo` a `lib/party.dart`). Als de tota
la classe mana el més petit de la sala: si hi ha algú de 10 anys o menys,
es juguen en fàcil.

Des de la sala d'espera, el mestre pot repassar-los tots amb el botó
**Prova els jocs**: un per un, només al seu ordinador, amb jugadors de
l'ordinador als jocs de grup.

### Cadascú a la seva pantalla

| Minijoc | Com es juga |
| --- | --- |
| Càlcul llampec | Un camí de pedres: cada resultat és on comença l'operació següent. El teu personatge salta de pedra en pedra, i la pedra on ets i l'operació que toca es veuen ben destacades |
| Pluja de lletres | Prem cada lletra abans que caigui. Comença amb les mans sobre el teclat i només dues lletres (F i J), i n'hi va afegint; les que cauen omplen la pantalla d'aigua |
| Salta troncs | Espai per saltar. Hi ha fustes penjades per enfilar-s'hi, algunes amb un tronc a sobre, i ocells que hi volen: si hi caus a sobre, et fan saltar. Als de 13 anys hi ha també basses, piles de troncs i ocells baixos (↓ per ajupir-se). Els altres hi corren al teu costat com a fantasmes |
| La pagoda | Espai quan el pis és just a sobre: no té sostre, puja tant com aguanti |
| Caça sols | Fletxes ← →: agafa sols, esquiva pedres amb punxes |
| Lletres barrejades | Escriu la paraula amagada |
| Pregunta ràpida | Preguntes de nou temes amb quatre respostes: tria amb 1, 2, 3 o 4. Com més ràpid, més punts, i les ratxes d'encerts en donen més |
| Omple els buits | Un dibuix sense noms (el cos, la mà, la cara, els òrgans, el món, els punts cardinals): tria amb 1–4 el nom de la part que s'assenyala. Cada encert explica en una frase què és o per a què serveix, i cada error ensenya on va de debò el nom que has triat |
| Quants n'hi ha? | Compta el que es mou pel cel abans que desaparegui i escriu quants n'hi havia: en respondre, queden encerclats i numerats, en verd o en vermell |
| Fanals de colors | De quin color està pintada la paraula? Tots els fanals pengen d'una corda i cada opció és del color que representa. Prem 1, 2, 3 o 4 |
| El laberint del sol | Porta el teu personatge fins al sol amb les fletxes; els altres es veuen com a fantasmes pel camí. Cada laberint nou canvia de colors |
| Snake | Menja les lletres d'una paraula en ordre. La barra de la vora regula la velocitat amb el ratolí, i la fletxa del sentit en què ja va fa un esprint |
| Parelles | Gira cartes i troba les parelles |
| La lletra perduda | Quina lletra falta a la paraula? |
| Aparca el cotxe | Un pàrquing vist des de dalt: porta el cotxe a la plaça verda i atura'l recte. ↑ accelera, ↓ frena i fa marxa enrere, ← → gira, Espai frena |
| El cubell d'aigua | Dibuixa guies amb el ratolí perquè l'aigua del cubell gran ompli el petit: amb la meitat n'hi ha prou. L'aigua surt quan deixes anar el llapis. La tecla R, o el botó vermell, torna a començar el mateix nivell, i si es perd massa aigua es repeteix sol |
| Encén les bombetes | Clica els cables per girar-los i tanca el circuit: el corrent surt del + de la pila, passa per la bombeta i torna al −. Els cables units al + són vermells i els units al −, blaus; quan la volta es tanca, es veu circular el corrent. Comença amb un exemple que es fa sol; després hi ha interruptors, cables que es divideixen i peces de fusta i plàstic, que no deixen passar el corrent |
| El taller de colors | Clica els pots per barrejar pintura gota a gota i pinta cada part del dibuix del color que demana. Comença amb l'arc de Sant Martí i els tres primaris; després hi ha altres dibuixos, amb blanc i negre. Si la barreja no és la bona, diu què hi falta o què hi sobra, i les bones queden apuntades en una llibreta |
| El túnel infinit | Un túnel futurista que no s'acaba mai, amb vuit carrils en cercle: ← → fa la volta per terra, parets i sostre. Només s'ha d'esquivar el que ve (blocs, blocs que llisquen i làsers, de vegades en espiral), cada cop més de pressa. Els altres s'hi veuen com a fantasmes |
| Tir a les llaunes | Clica les llaunes que cauen: surten disparades. Les daurades deixen anar monedes que s'apilen a terra; les bombes exploten i embruten la pantalla una estona |
| La ploma | Que no caigui: mou la manxa amb ← → o el ratolí i prem-la amb Espai per bufar |
| Troba el company | Algú de la classe s'amaga entre la gent: troba'l i clica-hi. A cada company trobat canvia l'escenari (parc, platja, neu, fira de nit) i com es mou la gent |
| Para el rellotge | El rellotge es desenfoca i s'amaga: compta mentalment i prem Espai al segon que et demanen. Són tres rondes |

Tothom rep exactament el mateix joc (les mateixes operacions, paraules i
obstacles), perquè la partida sigui justa. Segons el minijoc, dura més o
menys: «Para el rellotge» i les preguntes són més curts.

**Teclat o ratolí.** La majoria de minijocs són per practicar el teclat. Si
algú clica dues vegades seguides amb el ratolí en un d'aquests, surt un
avís: «Aquest joc és amb el teclat, no amb el ratolí!». Els que sí que fan
servir el ratolí són a `mouseGames`, a `lib/minigames.dart`.

### Les preguntes

«Pregunta ràpida» barreja nou temes i canvia de tema a cada pregunta:
matemàtiques, el temps (amb rellotges per llegir), geometria (amb figures),
mapes (continents en un mapamundi, la brúixola, un plànol amb caselles),
banderes, geografia (capitals, rius, muntanyes, Catalunya), natura i
ciència, llengua i anglès. Moltes es generen a l'atzar (operacions,
rellotges, banderes de 33 països...) i la resta surten d'un banc de més de
cent fets, cadascun marcat per a 9 anys, per a 13 o per a tothom. No es
repeteix cap pregunta mentre n'hi hagi de noves.

Per afegir-ne, edita les llistes del final de `lib/quiz_bank.dart`: cada
fet és una línia per idioma, amb la pregunta, la resposta bona i les
dolentes separades per `|`.

### Tota la classe alhora

En aquests, tots els jugadors comparteixen el mateix joc: els alumnes envien
les seves jugades i les regles s'apliquen a la pàgina del mestre
(`lib/group.dart`). Cadascun necessita un mínim de jugadors.

| Minijoc | Com es juga | Jugadors |
| --- | --- | --- |
| Tocat i enfonsat | Primer cada jugador col·loca un vaixell al mar de l'equip; després ataqueu el mar de l'altre escrivint la casella, com B4. El ratolí diu el nom de la casella però no dispara. Als de 9 anys el mar va de la A a la F. És sempre el primer minijoc del taulell | 2 |
| Blocs en equip | Tot l'equip omple la mateixa caixa: cadascú hi mou la seva peça alhora i les files són de tots | 2 |
| Dibuixa-ho! | Un de cada equip dibuixa amb el ratolí i els altres escriuen què és. Cada torn comença dient si dibuixes o endevines, no es para entre dibuixos i al final surt una galeria amb tots | 4 |
| Cursa de teclat | Tots al mateix circuit vist des de dalt, nou cada vegada, que envolta la paraula i les mans sobre el teclat: escriu paraules per fer voltes i mira on van els altres | 1 |
| Cursa d'obstacles | Llisques cap al fons de la pantalla per una pista al cel amb una càpsula del teu color i la teva cara: ← → canvia de carril (la pista s'inclina), Espai salta, ↓ s'aixafa. Hi ha blocs, murs, barres, forats i pèndols, turbos a terra que et donen una empenta, i els altres hi van com a fantasmes | 1 |

### Pedagògics i d'oci

La durada és el màxim de cada minijoc, sense els 12 segons d'instruccions:
90 segons si no es diu res més. Els marcats amb 🏁 s'acaben abans si algú
acaba: a Tic-Toc, quan un jugador ha fet els tres intents; a Tocat i
enfonsat, quan un equip enfonsa tota la flota de l'altre. Si el minijoc és
el primer de la partida, dura 60 segons com a molt.

**Jocs pedagògics**

| Joc | Què treballa | Durada aprox. |
|---|---|---|
| Cursa de teclat | mecanografia amb paraules | 1 min 30 s |
| Pluja de lletres | mecanografia, lletra a lletra | 1 min 30 s |
| Càlcul llampec | càlcul mental | 1 min 30 s |
| Quants n'hi ha? | comptar i memòria visual | 1 min 30 s |
| Lletres barrejades | ortografia i vocabulari | 1 min 30 s |
| La lletra perduda | ortografia | 1 min |
| Snake | lletrejar una paraula en ordre | 1 min 30 s |
| Pregunta ràpida | cultura general | 1 min |
| Omple els buits | vocabulari, posar nom a les parts d'un dibuix | 1 min 30 s |
| La balança | densitat i pes | 2 min 15 s |
| Encén les bombetes | electricitat: circuits, interruptors, conductors i aïllants | 2 min |
| El taller de colors | barreges de colors: primaris, secundaris, proporcions, blanc i negre | 1 min 30 s |
| El cubell d'aigua | gravetat (dubtós: també és un joc de dibuixar camins) | 2 min |
| Fanals de colors | atenció, color contra paraula (dubtós) | 1 min 30 s |
| Parelles | memòria (dubtós) | 1 min 30 s |

**Jocs d'oci**

| Joc | Tipus | Durada aprox. |
|---|---|---|
| Salta troncs | reflexos | 1 min 30 s |
| Apaga focs | reflexos | 1 min 30 s |
| Cursa d'obstacles | reflexos, tots alhora | 1 min 30 s |
| El túnel infinit | reflexos | 1 min 30 s |
| Tir a les llaunes | punteria amb el ratolí | 1 min 30 s |
| La ploma | habilitat | 1 min |
| La pagoda | precisió | 1 min |
| La pagoda per equips | precisió, per equips | 1 min |
| Tic-Toc 🏁 | comptar segons mentalment | 46 s |
| El laberint del sol | laberint | 1 min |
| Aparca el cotxe | conducció | 1 min 30 s |
| Blocs en equip | encaixar peces, per equips | 1 min 30 s |
| Destrossa-ho tot | joc lliure; es juga al final, després de dir qui guanya, i no dona punts | 1 min 30 s |
| Troba el company | buscar entre la gent (a vegades amb una pista per llegir) | 1 min |
| Tocat i enfonsat 🏁 | estratègia per equips (coordenades com B4) | 3 min 40 s (nivell fàcil) o 3 min 45 s (difícil) |
| Dibuixa-ho! | dibuixar i endevinar | 1 min 30 s |

## Com s'executa i es publica

Cal Flutter 3.10 o més nou (https://docs.flutter.dev/get-started/install).

    flutter pub get
    flutter test

Per provar tota la partida en un sol ordinador, amb robots fent d'alumnes i
sense servidor:

    flutter run -d chrome -t tool/preview_party.dart

Per jugar de debò calen les claus de Supabase (vegeu més avall):

    flutter run -d chrome --dart-define-from-file=supabase.json

i la pàgina del mestre s'obre afegint `#admin` o `?admin` a l'adreça.

A GitHub la publicació és automàtica: `.github/workflows/pages.yml` prova,
compila i publica el joc a cada push a `main`, i hi afegeix la pàgina
`/admin`. Activa-ho un sol cop a Settings → Pages → Source: **GitHub
Actions**, i defineix les variables de repositori (Settings → Secrets and
variables → Actions → Variables):

| Variable | Per a què |
| --- | --- |
| `SUPABASE_URL` | L'adreça del projecte de Supabase |
| `SUPABASE_ANON_KEY` | La clau pública del projecte |
| `ADMIN_PIN` | La clau de la pàgina del mestre (opcional) |

## Supabase

El joc fa servir Supabase Realtime (pla gratuït), sense taules de base de
dades:

1. Crea un projecte gratuït a https://supabase.com.
2. Copia `supabase.example.json` a `supabase.json` i omple-hi la Project URL
   i la clau anon (o publishable) de Project Settings → API. Aquesta clau
   està pensada per ser pública; igualment, git ignora `supabase.json`.
3. A Realtime → Settings, comprova que els canals públics estan permesos.

Hi ha una sola sala: tothom qui obre la pàgina hi entra. La pàgina del
mestre és qui porta la partida i l'envia a tothom; els alumnes li envien la
seva puntuació cada 2 segons per un canal que només escolta el mestre, de
manera que una classe de 30 gasta pocs missatges. **Límits del pla
gratuït**: 200 connexions alhora i 2 milions de missatges al mes.

Les puntuacions venen de l'ordinador de cada alumne, de manera que això va
bé per a una classe, no per a una competició seriosa.

## Canviar el joc

| Per canviar | Edita |
| --- | --- |
| Caselles del taulell i caselles especials | `boardSquares` i `squareKind` a `lib/party.dart` |
| Quant avança cada equip i qui es queda la casella | `roll` i `_settle` a `lib/party.dart` |
| Quant duren els resultats i el taulell abans de seguir sols | `resultsSeconds` i `boardSeconds` a `lib/party.dart` |
| Minijocs que duren menys o més que els altres | `shortGames`, `extraSeconds` i `olderExtra` a `lib/party.dart` |
| Fins a quina edat es juga en fàcil | `easyUpTo` a `lib/party.dart` |
| El minijoc que obre sempre el taulell (ara «Tocat i enfonsat») | `firstGame` a `lib/party.dart`; buit perquè no n'hi hagi cap |
| Minijocs d'obertura i la seva durada | `openers` i `openingSeconds` a `lib/party.dart` |
| Temps per tirar el dau | `rollSeconds` i `awaySeconds` a `lib/party.dart` |
| Segons d'instruccions abans de cada minijoc | `introSeconds` a `lib/party.dart` |
| Afegir preguntes, països, banderes o paraules en anglès | les llistes del final de `lib/quiz_bank.dart` |
| Afegir un minijoc | una classe que estén `MiniGame` i una línia a `minis`, a `lib/minigames.dart`, més els textos `m_nom` i `h_nom` |
| Textos del joc de taulell | `lib/party_strings.dart`, en tots els idiomes |
| Paraules | `lib/words.dart` |
| Personatges i colors | `allLooks` i `scooterColors` a `lib/painter.dart` |
| Colors del taulell i dels equips | `Vint` a `lib/minigames.dart` |

## On és cada cosa

| Fitxer | Què conté |
| --- | --- |
| `lib/main.dart` | Les pantalles: entrada, sala d'espera, equips, taulell, resultats i els controls del mestre |
| `lib/party.dart` | Les regles de la partida: sala, equips, rondes, taulell, i com es parlen el mestre i els alumnes |
| `lib/party_supabase.dart` | L'enllaç amb Supabase Realtime |
| `lib/board.dart`, `lib/board_scene.dart` | El taulell: el camí i els equips que hi salten, i el prat d'abans amb les rodes de fusta |
| `lib/minigames.dart`, `lib/minigames_extra.dart` | Els minijocs que cadascú juga a la seva pantalla |
| `lib/group.dart`, `lib/minigames_group.dart`, `lib/group_strings.dart` | Els minijocs de tota la classe: les regles, les pantalles i els textos |
| `lib/minigames_live.dart` | Els jocs on tothom es veu avançar: el circuit (amb paraules o amb exercicis de dits) i la cursa d'obstacles |
| `lib/minigames_labels.dart` | «Omple els buits»: els dibuixos, on va cada nom, els noms i la frase de cada part (`labelFacts`) en cada idioma |
| `lib/minigames_air.dart` | «Tir a les llaunes» i «La ploma» |
| `lib/minigames_park.dart` | «Aparca el cotxe» |
| `lib/minigames_water.dart` | «El cubell d'aigua» |
| `lib/minigames_wires.dart` | «Encén les bombetes» |
| `lib/minigames_paints.dart` | «El taller de colors» |
| `lib/minigames_tunnel.dart` | «El túnel infinit» |
| `lib/runner.dart` | Un corredor vist d'esquena que ja no es fa servir |
| `lib/tryout.dart` | La prova dels minijocs des de la pàgina del mestre (botó «Prova els jocs» a la sala d'espera): un per un, només en aquest ordinador, amb jugadors de l'ordinador als jocs de grup |
| `lib/sea_art.dart` | Amb què es pinta «Tocat i enfonsat»: el tauler d'acer, l'aigua i el radar, els vaixells, el foc, els esquitxos i les tecles de la lliçó de coordenades |
| `lib/board_space.dart` | El taulell a l'espai: cada casella és un planeta en una òrbita de llum, de la Terra fins al sol. Amb `spaceBoard = false` a `lib/board.dart` torna el prat de `board_scene.dart` |
| `lib/minigames_blocks.dart` | Les peces de Blocs en equip: formes i colors |
| `lib/minigames_wall.dart` | Blocs en equip: una caixa per equip, on tothom mou la seva peça alhora |
| `lib/quiz_bank.dart` | Les preguntes de «Pregunta ràpida»: temes, nivells i dibuixos |
| `lib/group_art.dart` | Els fons dels minijocs de tota la classe |
| `lib/party_strings.dart` | Els textos del joc de taulell |
| `lib/game.dart`, `lib/painter.dart` | La cursa de teclat antiga, en una sola carretera, i els animals |
| `lib/characters.dart` | Els personatges que són objectes (barret, bota, tetera, robot, cactus, tren) i els estils de dibuix |
| `lib/welcome.dart` | La benvinguda al taulell i el dibuix de la tecla Enter |
| `lib/space.dart` | La galàxia de les primeres pantalles i el dinosaure de la sala d'espera |
| `lib/lessons.dart`, `lib/words.dart` | Operacions de mates i llistes de paraules |
| `lib/settings.dart` | El que es desa a cada ordinador: nom, edat, personatge, idioma |
| `tool/preview_party.dart` | Una partida de prova amb robots |
| `test/` | Proves de la partida, dels minijocs i de la cursa |

Les fonts, Lilita One i Rubik, tenen les llicències a `assets/fonts`.
