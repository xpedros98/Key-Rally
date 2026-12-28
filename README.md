# Joc Rally

*[Read it in English](README.en.md)*

Un joc de taulell per equips per jugar a classe, fet amb Flutter. El mestre
obre una sala, els alumnes hi entren des del seu ordinador i trien
personatge, i quan el mestre dona la sortida es formen dos equips a l'atzar.
Cada ronda és un minijoc (mecanografia, càlcul, memòria, reflexos...) que
cadascú juga a la seva pantalla; l'equip que treu més bona mitjana avança
més caselles al taulell. Una partida de 8 rondes dura prop d'una hora.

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
   escriuen el nom, trien personatge, vehicle i color i premen **Entra!**.
   Es queden a la sala d'espera, on veuen qui més hi ha.
3. El mestre tria les rondes, els minuts per minijoc i el nivell (9 o
   13 anys) i prem **Comença la partida**.
4. Surten **dos equips** fets a l'atzar, tan igualats com es pugui. El
   mestre els pot tornar a barrejar.
5. A cada ronda: el taulell diu quin minijoc toca, surten les instruccions
   amb un compte enrere, tothom juga alhora, es veuen els resultats i els
   peons avancen pel taulell.
6. Després de l'última ronda guanya l'equip que ha arribat més lluny, i es
   mostren els millors jugadors.

El mestre fa avançar cada pas amb un sol botó gros, i pot acabar un minijoc
abans d'hora. Qui arriba tard entra a l'equip que té menys jugadors; qui
marxa continua al seu equip, marcat com a absent.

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

50 caselles, de la SORTIDA a la META, en un full d'estil antic. Després de
cada minijoc:

- l'equip que guanya la ronda avança de 4 a 6 caselles i l'altre de 2 a 4
  (en cas d'empat, de 3 a 5 tots dos);
- una casella amb **estrella** (vent a favor) dona 2 caselles més;
- una casella amb **bassal** en treu 2.

La puntuació d'un equip a cada ronda és la **mitjana** dels seus jugadors,
de manera que tenir un jugador més no dona avantatge.

## Els minijocs

Cada partida en tria uns quants a l'atzar entre tots els que hi ha, sense
repetir-ne, i procura no repetir els de la partida anterior. Tots es juguen
amb el teclat i tots tenen dos nivells: 9 anys i 13 anys.

| Minijoc | Com es juga |
| --- | --- |
| Cursa de teclat | Escriu les paraules; cada lletra correcta et fa avançar. Espai: turbo |
| Càlcul llampec | Escriu el resultat de cada operació |
| Pluja de lletres | Prem cada lletra abans que toqui a terra |
| Salta troncs | Espai per saltar |
| Memòria de fletxes | Repeteix la seqüència amb les fletxes |
| Caça sols | Fletxes ← →: agafa sols, esquiva pedres amb punxes |
| Lletres barrejades | Escriu la paraula amagada |
| Pregunta ràpida | Tria la resposta amb 1, 2, 3 o 4; com més ràpid, més punts |

N'hi ha vuit més a `lib/minigames_extra.dart`. Tothom rep exactament el
mateix joc (les mateixes operacions, paraules i obstacles), perquè la
partida sigui justa.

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
| Quant avança cada equip | `_settle` a `lib/party.dart` |
| Segons d'instruccions abans de cada minijoc | `introSeconds` a `lib/party.dart` |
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
| `lib/board.dart` | El dibuix del taulell |
| `lib/minigames.dart`, `lib/minigames_extra.dart` | Els minijocs |
| `lib/party_strings.dart` | Els textos del joc de taulell |
| `lib/game.dart`, `lib/painter.dart` | La cursa de teclat (ara un minijoc) i els personatges |
| `lib/lessons.dart`, `lib/words.dart` | Operacions de mates i llistes de paraules |
| `lib/settings.dart` | El que es desa a cada ordinador: nom, personatge, idioma |
| `tool/preview_party.dart` | Una partida de prova amb robots |
| `test/` | Proves de la partida, dels minijocs i de la cursa |

Les fonts, Lilita One i Rubik, tenen les llicències a `assets/fonts`.
