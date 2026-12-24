# Joc Rally

*[Read it in English](README.en.md)*

Un joc de curses per aprendre a escriure amb el teclat, en català, castellà
i anglès, fet amb Flutter. Condueixes un animal per una carretera al
capvespre: cada tecla correcta et fa avançar. Ensenya mecanografia pas a
pas, fa practicar el càlcul mental, i s'hi pot jugar sol contra un rival o
en línia amb tothom qui obri l'enllaç, en una carretera infinita o en un
circuit on es compten les voltes.

Està fet per ensenyar, no per castigar: les errades et frenen però no
t'aturen mai, les capses de regal ajuden pel camí, i qui es queda enrere rep
un coet per tornar al davant.

El joc s'obre en català. El botó de dalt a la dreta canvia l'idioma:
Català → Español → English.

## Contingut

- [Com s'executa](#com-sexecuta)
- [Com es juga](#com-es-juga)
- [Què es pot practicar](#què-es-pot-practicar)
- [El curs de dits i la guia de mans](#el-curs-de-dits-i-la-guia-de-mans)
- [Objectes a la carretera](#objectes-a-la-carretera)
- [El teu pilot](#el-teu-pilot)
- [Curses en línia](#curses-en-línia)
- [Canviar el joc](#canviar-el-joc)
- [On és cada cosa](#on-és-cada-cosa)

## Com s'executa

Cal Flutter 3.10 o més nou (https://docs.flutter.dev/get-started/install).
Comprova la instal·lació amb `flutter doctor`.

Obre un terminal en aquesta carpeta. Només la primera vegada, afegeix les
carpetes de plataforma:

    flutter create .

Això conserva el codi que ja hi ha. Després:

    flutter pub get
    flutter run -d chrome

Per a altres dispositius, llista'ls amb `flutter devices` i fes servir el nom
que surt, com ara `flutter run -d windows`, `-d macos`, `-d linux` o
l'identificador del mòbil. A Windows, la versió d'escriptori també necessita
tenir activat el Mode de desenvolupador.

Per publicar-lo com a pàgina web, compila'l i puja la carpeta `build/web` a
qualsevol allotjament estàtic (GitHub Pages, Cloudflare Pages, Netlify...):

    flutter build web --release

A GitHub això és automàtic: `.github/workflows/pages.yml` prova, compila i
publica el joc a cada push a `main`. Activa-ho un sol cop al repositori, a
Settings → Pages → Source: **GitHub Actions**. El joc queda a
`https://<el-teu-usuari>.github.io/<repositori>/`. Per a la cursa en línia,
afegeix les variables de repositori `SUPABASE_URL` i `SUPABASE_ANON_KEY`
(Settings → Secrets and variables → Actions → Variables) i torna a executar
el workflow.

Executa les proves amb `flutter test`.

## Com es juga

| Tecla | Què fa |
| --- | --- |
| Lletres (o xifres a mates) | Escriu la paraula que es mostra. Cada tecla correcta et fa avançar un pas |
| Espai | Dispara el turbo quan la barra és plena |
| Enter | Dispara el coet, quan en tens un |
| Esc | Posa en pausa una cursa en solitari |

El teclat en pantalla funciona igual, per a mòbils i tauletes.

- **Turbo**: 25 tecles correctes seguides omplen la barra. L'espai dona
  5 segons en què cada tecla et fa avançar 1,6 passos. Una errada deixa la
  barra a la meitat i acaba el turbo.
- **Errades**: el pilot derrapa un moment i la ratxa torna a zero. No es
  treu mai res de la distància que ja has fet.
- **Cursa en solitari**: guanya el rival (granota 16 ppm, conill 28 ppm,
  mussol 46 ppm) fins a la meta. Les distàncies són curta, normal o llarga
  (90, 160 o 260 lletres).
- **Resultats**: paraules per minut, precisió, temps, millor ratxa i les
  lletres que més has fallat. Aquestes lletres surten més sovint a les
  paraules següents.
- **Rècords**: es desa la teva millor velocitat per a cada combinació de
  pràctica, rival i distància, al dispositiu.
- **Accents**: per defecte `a` val per `à` o `á`, i `c` val per `ç`. Marca
  «Exigeix accents, ç i ñ» per practicar la tecla de l'accent seguida de la
  vocal: l'accent obert `` ` `` per a `à è ò` i l'accent tancat `´` per a
  `é í ó ú`.

## Què es pot practicar

Tria-ho al menú, a **Què vols practicar**:

- **Paraules**: paraules reals en català, castellà o anglès, de 3 a 8
  lletres o de totes les llargades barrejades. Les paraules catalanes no
  porten l·l, ï ni ü.
- **Mates**: surt una operació, com ara `7 + 5 = ?`, i n'escrius el resultat
  amb les xifres. El teclat passa a xifres i, a diferència de les paraules,
  no il·lumina mai la tecla següent, perquè no es regali la resposta.
  Nivells: sumes (fins a 10 + 10), restes (sense resultats negatius), taules
  de multiplicar (del 2 al 10) i barreja, que hi afegeix divisions exactes.
- **Curs de dits**: mira la secció següent.

## El curs de dits i la guia de mans

Deu lliçons que comencen amb un dit sobre una tecla i n'afegeixen unes
quantes cada vegada. Cada lliçó només demana tecles ja apreses, de manera que
no has de buscar mai una tecla desconeguda.

| Lliçó | Tecles noves | Dits |
| --- | --- | --- |
| 1 | F J | Índexs a casa |
| 2 | D K | Dits del mig |
| 3 | S L | Anulars |
| 4 | A Ñ | Dits petits: fila completa |
| 5 | E I | Els dits del mig pugen |
| 6 | R U | Els índexs pugen |
| 7 | G H | Els índexs al centre |
| 8 | O T Y | Anular dret i índexs amunt |
| 9 | N M C V | Fila de baix |
| 10 | P B W Q X Z Ç | Les últimes lletres |

El català s'escriu amb el teclat espanyol: per això la lliçó 4 inclou la Ñ,
que és la tecla on descansa el dit petit dret, i la lliçó 10 hi afegeix la
Ç. En castellà no hi ha Ç, i en anglès ni Ç ni Ñ.

**Què escrius**: la meitat de les vegades una paraula real feta només amb les
tecles de la lliçó (`sala`, `falda`, `fada`...), i l'altra meitat un exercici
curt que insisteix en les tecles més noves (`fjjf`, `dkfd`...). Les primeres
lliçons són sobretot exercicis, perquè poques paraules fan servir només
aquelles lletres.

**La guia de mans** s'obre sola abans de la primera lliçó, i sempre que
vulguis amb el botó **Guia de mans**. Mostra un teclat pintat per dits, dues
mans descansant a la fila del mig amb la punta de cada dit del color de la
seva tecla, els polzes a la barra espaiadora, i quatre passos:

1. Busca els bonyets de la F i la J: hi descansen els dits índexs.
2. Els altres dits descansen un per tecla a la fila del mig.
3. Els polzes descansen sobre la barra espaiadora (el turbo).
4. Cada dit prem només les tecles del seu color i torna al seu lloc.

**Durant una lliçó** el teclat en pantalla es pinta per dits (petit rosa,
anular groc, del mig verd, índex blau), les tecles que no són de la lliçó
queden en gris, la tecla següent s'omple amb el color del seu dit, i la
línia de sobre diu quin dit toca («F: índex esquerre»).

## Objectes a la carretera

Hi ha capses de regal amb un `?` a la carretera cada 35 lletres, als mateixos
llocs per a tothom. Passa-hi per sobre per obrir-les:

- **Escut**: una bombolla al teu voltant. Les 2 errades següents no fan
  derrapar i conserven la ratxa i el turbo. Sí que compten per a la
  precisió, perquè els resultats siguin honestos.
- **Llamp**: la barra del turbo s'omple de cop. Prem espai per fer-lo servir.
- **Coet**: només per a qui va a la cua (mira més avall).

### El coet: ningú es queda al darrere

Ets «a la cua» quan vas 12 lletres o més per darrere del líder (el rival en
solitari; en línia, el millor jugador, i a més has d'anar darrere de tots els
altres). A la cua:

- cada capsa de regal et dona un coet, i
- si t'hi quedes 8 segons, arriba un coet tot sol.

Prem **Enter** o toca el botó del coet que fa pampallugues. En 2 segons et
porta just davant del líder, per sobre de les capses que hi hagi pel camí.
El que escrius continua comptant durant el vol. Les paraules per minut i la
precisió només compten el que has escrit, de manera que el coet no infla mai
el teu rècord.

## El teu pilot

La primera vegada que algú obre el joc, un quadre li demana el nom (els
altres el veuen en línia). El nom, i tot el que ve a continuació, es pot
canviar al menú, a **El teu pilot**, i es desa al dispositiu.

- **Animal**: guineu, granota, conill, mussol, gat, ós, panda o ratolí.
- **Vehicle**: moto, bici (les cames pedalen) o monopatí. Només canvia
  l'aspecte; tots van a la mateixa velocitat.
- **Color**: 10 colors per al vehicle, amb un sol toc.

## Curses en línia

Hi ha dues curses en línia, cadascuna amb el seu botó al menú. Són
independents: cadascuna té els seus jugadors i la seva classificació, i
només d'entrar-hi ja comença la teva cursa.

**Carretera infinita**: una carretera sense fi ni meta, compartida per tothom
qui hi entra. Cada jugador nou surt just darrere de l'últim conductor
(6 lletres enrere), o a la sortida si està sol. Un minimapa a dalt mostra
tots els conductors, de l'últim al primer.

**Circuit de voltes**: la carretera es tanca en un circuit de 100 lletres i
el que compta són les voltes.

- Tothom comença a la línia de sortida, amb zero voltes.
- Cada cop que passes per la línia sumes una volta («Volta completada!»).
- A dalt es veu el circuit des de sobre, amb un punt per jugador i la volta
  que estàs fent; la classificació mostra les voltes de cadascú.
- Qui et porta voltes d'avantatge circula igualment al teu costat quan us
  trobeu al mateix punt del circuit.
- Aquí el coet et fa avançar com a molt una volta.

A totes dues curses:

- Una classificació en directe en un racó mostra els 8 primers (els 3
  primers als mòbils), amb la teva fila destacada i afegida a baix si vas més
  enrere.
- A dalt es veu la teva posició (per exemple 3 / 6).
- Els altres jugadors circulen per la carretera amb el seu nom, animal,
  vehicle i color. Tancar la pestanya o prémer **Surt** et treu de la
  carretera.
- Les capses de regal i el coet també funcionen en línia, perquè qui arriba
  tard pugui atrapar els altres.
- Cadascú pot practicar una cosa diferent (paraules, mates o una lliçó) a la
  mateixa carretera.

Funciona amb Supabase Realtime (pla gratuït), sense taules de base de dades:

1. Crea un projecte gratuït a https://supabase.com.
2. Copia `supabase.example.json` a `supabase.json` i omple-hi la Project URL
   i la clau anon (o publishable) de Project Settings → API. Aquesta clau
   està pensada per ser pública; igualment, git ignora `supabase.json`.
3. A Realtime → Settings, comprova que els canals públics estan permesos.
4. Executa o compila amb les claus:

       flutter run -d chrome --dart-define-from-file=supabase.json
       flutter build web --release --dart-define-from-file=supabase.json

Sense claus, els botons de les curses en línia no surten i les curses en solitari
funcionen com sempre. Per provar les curses en línia amb bots i sense
Supabase:

    flutter run -d chrome -t tool/preview_online.dart

Aquesta vista prèvia també agafa opcions de l'adreça, per exemple
`?practice=lessons&lesson=3` o `?practice=math&math=2`.

**Límits del pla gratuït**: 200 jugadors connectats alhora i 2 milions de
missatges al mes. Per quedar-ne ben lluny, cada jugador envia la seva posició
com a molt un cop per segon i només mentre es mou; entremig, els altres
conductors s'animen. Les posicions venen del dispositiu de cada jugador, de
manera que això va bé per a classes i amics, no per a competició seriosa.

## Canviar el joc

| Per canviar | Edita |
| --- | --- |
| Paraules | `lib/words.dart`; afegeix paraules on vulguis |
| Velocitat dels rivals, distàncies, turbo | les constants del principi de `lib/game.dart` |
| Separació de les capses, distància de la cua, coet, escut | `boxGap`, `tailGap`, `tailSeconds`, `rocketSeconds`, `shieldHits` a `lib/game.dart` |
| Lliçons i les seves paraules extra | `lessons` i `lessonWords` a `lib/lessons.dart` |
| Nivells de mates | `mathProblem` a `lib/lessons.dart` |
| Animals i colors | `allLooks` i `scooterColors` a `lib/painter.dart` |
| Colors dels dits | `fingerColors` a `lib/hands.dart` |
| Qualsevol text | `lib/strings.dart`, en tots els idiomes |
| Idiomes i el seu ordre | `langNames` a `lib/strings.dart` |
| Freqüència d'enviament en línia i distància d'entrada | `sendEvery` i `spawnGap` a `lib/online.dart` |
| Llargada d'una volta del circuit | `lapLength` a `lib/game.dart` |

## On és cada cosa

| Fitxer | Què conté |
| --- | --- |
| `lib/main.dart` | Menú, teclat, quadre de la guia, classificació i resultats |
| `lib/game.dart` | Regles de la cursa: escriure, turbo, capses, escut, coet |
| `lib/lessons.dart` | Lliçons del curs de dits, exercicis i problemes de mates |
| `lib/hands.dart` | El dibuix de la guia de mans i els colors dels dits |
| `lib/painter.dart` | Animals, vehicles, capses de regal, coet i paisatge |
| `lib/online.dart` | Les curses en línia: enllaç amb Supabase, posicions, classificació |
| `lib/settings.dart` | Opcions desades, rècords, nom i pilot |
| `lib/strings.dart` | Text en pantalla en tots els idiomes |
| `lib/words.dart` | Llistes de paraules |
| `tool/preview_online.dart` | La carretera en línia amb bots, per provar-la |
| `test/widget_test.dart` | Proves de les regles, el curs, les mates i la cursa en línia |

Les fonts, Lilita One i Rubik, tenen les llicències a `assets/fonts`.
