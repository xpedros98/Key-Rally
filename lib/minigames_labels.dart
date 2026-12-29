// Fill in the gaps: a picture with its names missing (the body, its organs,
// a face, the world, the compass) and the names to put back, one by one.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'minigames.dart';
import 'quiz_bank.dart';

/// A place on a picture that has a name: where it points ([x], [y]) and
/// where its label goes ([tx], [ty]), all as parts of the picture's box.
/// A label can sit outside the box, at the end of a line.
class Spot {
  const Spot(this.key, this.x, this.y, [this.tx, this.ty]);
  final String key;
  final double x, y;
  final double? tx, ty;
}

/// A picture to label: how wide it is for its height, its spots, and
/// whether it is kept for the older class.
class Diagram {
  const Diagram(this.id, this.aspect, this.spots, {this.older = false});
  final String id;
  final double aspect;
  final List<Spot> spots;
  final bool older;
}

const _bodySpots = [
  Spot('head', .5, .06, 1.5, .05),
  Spot('neck', .5, .2, -.5, .17),
  Spot('shoulder', .7, .25, 1.5, .24),
  Spot('elbow', .17, .4, -.5, .4),
  Spot('hand', .88, .54, 1.5, .55),
  Spot('belly', .5, .47, -.5, .62),
  Spot('knee', .62, .76, 1.5, .77),
  Spot('foot', .36, .95, -.5, .93),
];

const _organSpots = [
  Spot('brain', .5, .08, 1.5, .07),
  Spot('lungs', .42, .33, -.5, .3),
  Spot('heart', .53, .37, 1.5, .31),
  Spot('liver', .42, .45, -.5, .46),
  Spot('stomach', .58, .46, 1.5, .47),
  Spot('kidneys', .6, .525, 1.5, .63),
  Spot('gut', .48, .59, -.5, .64),
];

const _faceSpots = [
  Spot('hair', .5, .1, -.3, .08),
  Spot('forehead', .5, .27, 1.3, .2),
  Spot('eyebrow', .35, .38, -.3, .3),
  Spot('eye', .65, .46, 1.3, .44),
  Spot('ear', .13, .52, -.3, .52),
  Spot('nose', .5, .58, 1.3, .63),
  Spot('cheek', .3, .65, -.3, .72),
  Spot('mouth', .5, .74, 1.3, .82),
  Spot('chin', .5, .9, -.3, .92),
];

const _handSpots = [
  Spot('thumb', .12, .47, -.34, .42),
  Spot('index', .36, .2, -.34, .14),
  Spot('middle', .5, .12, 1.34, .08),
  Spot('ring', .63, .2, 1.34, .26),
  Spot('little', .76, .34, 1.34, .46),
  Spot('palm', .54, .72, -.34, .76),
  Spot('wrist', .54, .96, 1.34, .92),
];

const _landSpots = [
  Spot('namerica', .222, .26),
  Spot('samerica', .333, .64),
  Spot('europe', .545, .2),
  Spot('africa', .556, .52),
  Spot('asia', .764, .26),
  Spot('oceania', .875, .73),
  Spot('antarctica', .5, .95),
];

const _seaSpots = [
  Spot('pacific', .075, .5),
  Spot('atlantic', .4, .4),
  Spot('indian', .715, .68),
  Spot('arctic', .32, .04),
];

/// Every picture, the easy ones first.
const diagrams = [
  Diagram('body', .5, _bodySpots),
  Diagram('hand', .8, _handSpots),
  Diagram('face', 1, _faceSpots),
  Diagram('world', 2, _landSpots),
  Diagram('compass', 1, [
    Spot('north', .5, .05),
    Spot('east', .95, .5),
    Spot('south', .5, .95),
    Spot('west', .05, .5),
  ]),
  Diagram('organs', .5, _organSpots, older: true),
  Diagram('hand', .8, _handSpots, older: true),
  Diagram('world', 2, [..._landSpots, ..._seaSpots], older: true),
  Diagram(
      'compass',
      1,
      [
        Spot('north', .5, .05),
        Spot('northeast', .83, .17),
        Spot('east', .95, .5),
        Spot('southeast', .83, .83),
        Spot('south', .5, .95),
        Spot('southwest', .17, .83),
        Spot('west', .05, .5),
        Spot('northwest', .17, .17),
      ],
      older: true),
];

/// The names, and the game's own texts.
const labelStrings = <String, Map<String, String>>{
  'ca': {
    'm_labels': 'Omple els buits',
    'h_labels':
        "Al dibuix hi falten els noms! Mira quina part s'assenyala i prem el número del nom que li toca: 1, 2, 3 o 4.",
    'ask': 'Com es diu el que assenyala la fletxa?',
    'done': 'Complet!',
    'd_body': 'El cos',
    'd_face': 'La cara',
    'd_organs': 'Els òrgans',
    'd_world': 'El món',
    'd_hand': 'La mà',
    'thumb': 'polze',
    'index': 'índex',
    'middle': 'dit del mig',
    'ring': 'anular',
    'little': 'dit petit',
    'palm': 'palmell',
    'wrist': 'canell',
    'thisis': 'Això és:',
    'd_compass': 'Els punts cardinals',
    'head': 'cap',
    'neck': 'coll',
    'shoulder': 'espatlla',
    'elbow': 'colze',
    'hand': 'mà',
    'belly': 'panxa',
    'knee': 'genoll',
    'foot': 'peu',
    'brain': 'cervell',
    'lungs': 'pulmons',
    'heart': 'cor',
    'liver': 'fetge',
    'stomach': 'estómac',
    'kidneys': 'ronyons',
    'gut': 'intestins',
    'hair': 'cabells',
    'forehead': 'front',
    'eyebrow': 'cella',
    'eye': 'ull',
    'ear': 'orella',
    'nose': 'nas',
    'cheek': 'galta',
    'mouth': 'boca',
    'chin': 'barbeta',
    'namerica': 'Amèrica del Nord',
    'samerica': 'Amèrica del Sud',
    'europe': 'Europa',
    'africa': 'Àfrica',
    'asia': 'Àsia',
    'oceania': 'Oceania',
    'antarctica': 'Antàrtida',
    'pacific': 'oceà Pacífic',
    'atlantic': 'oceà Atlàntic',
    'indian': 'oceà Índic',
    'arctic': 'oceà Àrtic',
    'north': 'nord',
    'south': 'sud',
    'east': 'est',
    'west': 'oest',
    'northeast': 'nord-est',
    'southeast': 'sud-est',
    'southwest': 'sud-oest',
    'northwest': 'nord-oest',
  },
  'es': {
    'm_labels': 'Rellena los huecos',
    'h_labels':
        '¡Al dibujo le faltan los nombres! Mira qué parte se señala y pulsa el número del nombre que le toca: 1, 2, 3 o 4.',
    'ask': '¿Cómo se llama lo que señala la flecha?',
    'done': '¡Completo!',
    'd_body': 'El cuerpo',
    'd_face': 'La cara',
    'd_organs': 'Los órganos',
    'd_world': 'El mundo',
    'd_hand': 'La mano',
    'thumb': 'pulgar',
    'index': 'índice',
    'middle': 'dedo medio',
    'ring': 'anular',
    'little': 'meñique',
    'palm': 'palma',
    'wrist': 'muñeca',
    'thisis': 'Esto es:',
    'd_compass': 'Los puntos cardinales',
    'head': 'cabeza',
    'neck': 'cuello',
    'shoulder': 'hombro',
    'elbow': 'codo',
    'hand': 'mano',
    'belly': 'barriga',
    'knee': 'rodilla',
    'foot': 'pie',
    'brain': 'cerebro',
    'lungs': 'pulmones',
    'heart': 'corazón',
    'liver': 'hígado',
    'stomach': 'estómago',
    'kidneys': 'riñones',
    'gut': 'intestinos',
    'hair': 'pelo',
    'forehead': 'frente',
    'eyebrow': 'ceja',
    'eye': 'ojo',
    'ear': 'oreja',
    'nose': 'nariz',
    'cheek': 'mejilla',
    'mouth': 'boca',
    'chin': 'barbilla',
    'namerica': 'América del Norte',
    'samerica': 'América del Sur',
    'europe': 'Europa',
    'africa': 'África',
    'asia': 'Asia',
    'oceania': 'Oceanía',
    'antarctica': 'Antártida',
    'pacific': 'océano Pacífico',
    'atlantic': 'océano Atlántico',
    'indian': 'océano Índico',
    'arctic': 'océano Ártico',
    'north': 'norte',
    'south': 'sur',
    'east': 'este',
    'west': 'oeste',
    'northeast': 'noreste',
    'southeast': 'sureste',
    'southwest': 'suroeste',
    'northwest': 'noroeste',
  },
  'en': {
    'm_labels': 'Fill in the gaps',
    'h_labels':
        'The picture has lost its names! See which part is pointed at and press the number of its name: 1, 2, 3 or 4.',
    'ask': 'What is the arrow pointing at?',
    'done': 'Complete!',
    'd_body': 'The body',
    'd_face': 'The face',
    'd_organs': 'The organs',
    'd_world': 'The world',
    'd_hand': 'The hand',
    'thumb': 'thumb',
    'index': 'index finger',
    'middle': 'middle finger',
    'ring': 'ring finger',
    'little': 'little finger',
    'palm': 'palm',
    'wrist': 'wrist',
    'thisis': 'This is:',
    'd_compass': 'The compass',
    'head': 'head',
    'neck': 'neck',
    'shoulder': 'shoulder',
    'elbow': 'elbow',
    'hand': 'hand',
    'belly': 'belly',
    'knee': 'knee',
    'foot': 'foot',
    'brain': 'brain',
    'lungs': 'lungs',
    'heart': 'heart',
    'liver': 'liver',
    'stomach': 'stomach',
    'kidneys': 'kidneys',
    'gut': 'intestines',
    'hair': 'hair',
    'forehead': 'forehead',
    'eyebrow': 'eyebrow',
    'eye': 'eye',
    'ear': 'ear',
    'nose': 'nose',
    'cheek': 'cheek',
    'mouth': 'mouth',
    'chin': 'chin',
    'namerica': 'North America',
    'samerica': 'South America',
    'europe': 'Europe',
    'africa': 'Africa',
    'asia': 'Asia',
    'oceania': 'Oceania',
    'antarctica': 'Antarctica',
    'pacific': 'Pacific Ocean',
    'atlantic': 'Atlantic Ocean',
    'indian': 'Indian Ocean',
    'arctic': 'Arctic Ocean',
    'north': 'north',
    'south': 'south',
    'east': 'east',
    'west': 'west',
    'northeast': 'north-east',
    'southeast': 'south-east',
    'southwest': 'south-west',
    'northwest': 'north-west',
  },
};

/// A line about each thing, shown when its name goes in: the game is for
/// learning them, not only for matching words.
const labelFacts = <String, Map<String, String>>{
  'ca': {
    'head': "Dins del cap hi ha el cervell, protegit pel crani.",
    'neck': "El coll uneix el cap amb el tronc i el deixa girar.",
    'shoulder': "L'espatlla és l'articulació que uneix el braç amb el tronc.",
    'elbow': "El colze és l'articulació que deixa doblegar el braç.",
    'hand': "A cada mà hi tenim cinc dits.",
    'belly': "Dins la panxa hi ha l'estómac i els intestins.",
    'knee': "El genoll és l'articulació que deixa doblegar la cama.",
    'foot': "Els peus ens aguanten drets i ens fan caminar.",
    'brain': "El cervell dirigeix tot el cos: amb ell pensem i recordem.",
    'lungs': "Els pulmons agafen l'oxigen de l'aire que respirem.",
    'heart': "El cor bomba la sang a tot el cos, sense parar mai.",
    'liver': "El fetge neteja la sang i ajuda a fer la digestió.",
    'stomach': "A l'estómac el menjar es barreja i es comença a desfer.",
    'kidneys': "Els ronyons filtren la sang i fabriquen l'orina.",
    'gut': "Als intestins el cos absorbeix els nutrients del menjar.",
    'hair': "Els cabells protegeixen el cap del sol i del fred.",
    'forehead': "El front és la part de la cara de sobre les celles.",
    'eyebrow': "Les celles eviten que la suor ens entri als ulls.",
    'eye': "Amb els ulls hi veiem: és el sentit de la vista.",
    'ear': "Amb les orelles hi sentim: és el sentit de l'oïda.",
    'nose': "Amb el nas olorem i respirem: és el sentit de l'olfacte.",
    'cheek': "Les galtes són els costats tous de la cara.",
    'mouth': "Amb la boca mengem i parlem; la llengua nota els gustos.",
    'chin': "La barbeta és la part de sota de la cara.",
    'thumb': "El polze és el dit gros: quan escrius, prem la barra d'espai.",
    'index': "Al teclat, els índexs descansen a la F i a la J.",
    'middle': "El dit del mig és el més llarg de la mà.",
    'ring': "A l'anular és on se solen portar els anells.",
    'little': "El dit petit prem les tecles dels extrems del teclat.",
    'palm': "El palmell és la part plana de dins de la mà.",
    'wrist': "El canell és l'articulació que uneix la mà amb el braç.",
    'namerica':
        "A l'Amèrica del Nord hi ha el Canadà, els Estats Units i Mèxic.",
    'samerica': "A l'Amèrica del Sud hi ha la selva de l'Amazones i els Andes.",
    'europe': "Europa és el continent on vivim.",
    'africa': "A l'Àfrica hi ha el desert del Sàhara i el riu Nil.",
    'asia': "Àsia és el continent més gran i on viu més gent.",
    'oceania': "Oceania és el continent més petit; hi ha Austràlia.",
    'antarctica': "L'Antàrtida és al pol Sud i està coberta de gel.",
    'pacific': "El Pacífic és l'oceà més gran de la Terra.",
    'atlantic': "L'Atlàntic separa Europa i Àfrica d'Amèrica.",
    'indian': "L'Índic banya el sud d'Àsia i l'est d'Àfrica.",
    'arctic': "L'Àrtic envolta el pol Nord i és l'oceà més petit.",
    'north': "El nord és cap on assenyala l'agulla de la brúixola.",
    'south': "El sud és el punt oposat al nord.",
    'east': "Per l'est surt el sol cada matí.",
    'west': "Per l'oest es pon el sol cada vespre.",
    'northeast': "El nord-est queda entre el nord i l'est.",
    'southeast': "El sud-est queda entre el sud i l'est.",
    'southwest': "El sud-oest queda entre el sud i l'oest.",
    'northwest': "El nord-oest queda entre el nord i l'oest.",
  },
  'es': {
    'head': "Dentro de la cabeza está el cerebro, protegido por el cráneo.",
    'neck': "El cuello une la cabeza con el tronco y la deja girar.",
    'shoulder': "El hombro es la articulación que une el brazo con el tronco.",
    'elbow': "El codo es la articulación que deja doblar el brazo.",
    'hand': "En cada mano tenemos cinco dedos.",
    'belly': "Dentro de la barriga están el estómago y los intestinos.",
    'knee': "La rodilla es la articulación que deja doblar la pierna.",
    'foot': "Los pies nos sostienen de pie y nos hacen caminar.",
    'brain': "El cerebro dirige todo el cuerpo: con él pensamos y recordamos.",
    'lungs': "Los pulmones toman el oxígeno del aire que respiramos.",
    'heart': "El corazón bombea la sangre a todo el cuerpo, sin parar nunca.",
    'liver': "El hígado limpia la sangre y ayuda a hacer la digestión.",
    'stomach': "En el estómago la comida se mezcla y se empieza a deshacer.",
    'kidneys': "Los riñones filtran la sangre y fabrican la orina.",
    'gut': "En los intestinos el cuerpo absorbe los nutrientes de la comida.",
    'hair': "El pelo protege la cabeza del sol y del frío.",
    'forehead': "La frente es la parte de la cara de encima de las cejas.",
    'eyebrow': "Las cejas evitan que el sudor nos entre en los ojos.",
    'eye': "Con los ojos vemos: es el sentido de la vista.",
    'ear': "Con las orejas oímos: es el sentido del oído.",
    'nose': "Con la nariz olemos y respiramos: es el sentido del olfato.",
    'cheek': "Las mejillas son los lados blandos de la cara.",
    'mouth': "Con la boca comemos y hablamos; la lengua nota los sabores.",
    'chin': "La barbilla es la parte de abajo de la cara.",
    'thumb':
        "El pulgar es el dedo gordo: al escribir, pulsa la barra espaciadora.",
    'index': "En el teclado, los índices descansan en la F y en la J.",
    'middle': "El dedo medio es el más largo de la mano.",
    'ring': "En el anular es donde se suelen llevar los anillos.",
    'little': "El meñique pulsa las teclas de los extremos del teclado.",
    'palm': "La palma es la parte plana de dentro de la mano.",
    'wrist': "La muñeca es la articulación que une la mano con el brazo.",
    'namerica': "En América del Norte están Canadá, Estados Unidos y México.",
    'samerica': "En América del Sur están la selva del Amazonas y los Andes.",
    'europe': "Europa es el continente donde vivimos.",
    'africa': "En África están el desierto del Sáhara y el río Nilo.",
    'asia': "Asia es el continente más grande y donde vive más gente.",
    'oceania': "Oceanía es el continente más pequeño; allí está Australia.",
    'antarctica': "La Antártida está en el polo Sur y está cubierta de hielo.",
    'pacific': "El Pacífico es el océano más grande de la Tierra.",
    'atlantic': "El Atlántico separa Europa y África de América.",
    'indian': "El Índico baña el sur de Asia y el este de África.",
    'arctic': "El Ártico rodea el polo Norte y es el océano más pequeño.",
    'north': "El norte es hacia donde señala la aguja de la brújula.",
    'south': "El sur es el punto opuesto al norte.",
    'east': "Por el este sale el sol cada mañana.",
    'west': "Por el oeste se pone el sol cada tarde.",
    'northeast': "El noreste queda entre el norte y el este.",
    'southeast': "El sureste queda entre el sur y el este.",
    'southwest': "El suroeste queda entre el sur y el oeste.",
    'northwest': "El noroeste queda entre el norte y el oeste.",
  },
  'en': {
    'head': "Inside the head is the brain, protected by the skull.",
    'neck': "The neck joins the head to the body and lets it turn.",
    'shoulder': "The shoulder is the joint between the arm and the body.",
    'elbow': "The elbow is the joint that lets the arm bend.",
    'hand': "Each hand has five fingers.",
    'belly': "Inside the belly are the stomach and the intestines.",
    'knee': "The knee is the joint that lets the leg bend.",
    'foot': "Our feet hold us up and let us walk.",
    'brain': "The brain runs the whole body: we think and remember with it.",
    'lungs': "The lungs take oxygen from the air we breathe.",
    'heart': "The heart pumps blood round the whole body, never stopping.",
    'liver': "The liver cleans the blood and helps with digestion.",
    'stomach': "In the stomach food is mixed and starts to break down.",
    'kidneys': "The kidneys filter the blood and make urine.",
    'gut': "In the intestines the body takes in the nutrients from food.",
    'hair': "Hair protects the head from sun and cold.",
    'forehead': "The forehead is the part of the face above the eyebrows.",
    'eyebrow': "Eyebrows keep sweat from running into our eyes.",
    'eye': "We see with our eyes: that is the sense of sight.",
    'ear': "We hear with our ears: that is the sense of hearing.",
    'nose': "We smell and breathe with the nose: the sense of smell.",
    'cheek': "The cheeks are the soft sides of the face.",
    'mouth': "We eat and speak with the mouth; the tongue tastes.",
    'chin': "The chin is the bottom part of the face.",
    'thumb':
        "The thumb is the thick one: when you type, it presses the space bar.",
    'index': "On the keyboard, the index fingers rest on F and J.",
    'middle': "The middle finger is the longest one of the hand.",
    'ring': "The ring finger is where rings are usually worn.",
    'little':
        "The little finger presses the keys at the edges of the keyboard.",
    'palm': "The palm is the flat inside of the hand.",
    'wrist': "The wrist is the joint between the hand and the arm.",
    'namerica': "Canada, the United States and Mexico are in North America.",
    'samerica': "The Amazon rainforest and the Andes are in South America.",
    'europe': "Europe is the continent we live in.",
    'africa': "The Sahara desert and the river Nile are in Africa.",
    'asia': "Asia is the biggest continent, and where most people live.",
    'oceania': "Oceania is the smallest continent; Australia is there.",
    'antarctica': "Antarctica is at the South Pole and is covered in ice.",
    'pacific': "The Pacific is the biggest ocean on Earth.",
    'atlantic': "The Atlantic lies between Europe and Africa, and America.",
    'indian':
        "The Indian Ocean washes the south of Asia and the east of Africa.",
    'arctic': "The Arctic surrounds the North Pole and is the smallest ocean.",
    'north': "North is where the needle of a compass points.",
    'south': "South is the point opposite north.",
    'east': "The sun rises in the east every morning.",
    'west': "The sun sets in the west every evening.",
    'northeast': "North-east lies between north and east.",
    'southeast': "South-east lies between south and east.",
    'southwest': "South-west lies between south and west.",
    'northwest': "North-west lies between north and west.",
  },
};

Paint _p(Color c) => Paint()..color = c;
Paint _s(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

const _skin = Color(0xFFF2C9A0), _skinDark = Color(0xFFD9A273);

/// A child standing, arms a little out. [bare] is for looking inside: pale
/// and with no clothes drawn on.
void paintFigure(Canvas c, Rect b, {bool bare = false}) {
  Offset at(double x, double y) =>
      Offset(b.left + x * b.width, b.top + y * b.height);
  final w = b.width;
  final skin = bare ? const Color(0xFFF7E3CF) : _skin;
  final limb = _s(skin, w * .19);
  final edge = _s(bare ? const Color(0xFFD9BFA6) : _skinDark, w * .23);
  for (final side in [-1.0, 1.0]) {
    double x(double v) => .5 + side * (v - .5);
    final leg = Path()
      ..moveTo(at(x(.6), .58).dx, at(0, .58).dy)
      ..lineTo(at(x(.62), .76).dx, at(0, .76).dy)
      ..lineTo(at(x(.64), .93).dx, at(0, .93).dy);
    final arm = Path()
      ..moveTo(at(x(.7), .26).dx, at(0, .26).dy)
      ..lineTo(at(x(.83), .4).dx, at(0, .4).dy)
      ..lineTo(at(x(.88), .53).dx, at(0, .53).dy);
    c.drawPath(leg, edge);
    c.drawPath(arm, edge..strokeWidth = w * .2);
    c.drawPath(leg, limb);
    c.drawPath(arm, limb..strokeWidth = w * .16);
    limb.strokeWidth = w * .19;
    edge.strokeWidth = w * .23;
    c.drawCircle(at(x(.88), .545), w * .1, _p(skin));
    c.drawOval(
        Rect.fromCenter(
            center: at(x(.66), .955), width: w * .3, height: w * .15),
        _p(bare ? skin : const Color(0xFF3B2A20)));
  }
  final body = RRect.fromRectAndRadius(
      Rect.fromPoints(at(.28, .22), at(.72, .62)), Radius.circular(w * .16));
  c.drawRect(Rect.fromPoints(at(.44, .16), at(.56, .24)), _p(skin));
  c.drawRRect(body, _p(bare ? skin : const Color(0xFF2F7FBF)));
  if (!bare) {
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromPoints(at(.28, .52), at(.72, .66)),
            Radius.circular(w * .1)),
        _p(const Color(0xFFB5442E)));
  }
  c.drawRRect(body, _s(bare ? const Color(0xFFD9BFA6) : Vint.ink, w * .025));
  final head = at(.5, .095);
  c.drawCircle(head, w * .19, _p(skin));
  c.drawCircle(
      head, w * .19, _s(bare ? const Color(0xFFD9BFA6) : Vint.ink, w * .025));
  if (bare) return;
  c.drawArc(Rect.fromCircle(center: head, radius: w * .19), math.pi * 1.05,
      math.pi * .9, false, _s(const Color(0xFF6B4322), w * .09));
  for (final side in [-1.0, 1.0]) {
    c.drawCircle(head + Offset(side * w * .07, 0), w * .022, _p(Vint.ink));
  }
  c.drawArc(
      Rect.fromCenter(
          center: head + Offset(0, w * .05), width: w * .14, height: w * .1),
      .2,
      math.pi - .4,
      false,
      _s(Vint.ink, w * .02));
}

void _organs(Canvas c, Rect b) {
  Offset at(double x, double y) =>
      Offset(b.left + x * b.width, b.top + y * b.height);
  final w = b.width;
  Rect oval(double x, double y, double rw, double rh) =>
      Rect.fromCenter(center: at(x, y), width: w * rw, height: b.height * rh);
  final ink = _s(Vint.ink, w * .014);
  // The brain, with its folds.
  final brain = oval(.5, .085, .28, .1);
  c.drawOval(brain, _p(const Color(0xFFF2A7B8)));
  c.drawOval(brain, ink);
  for (var i = -1; i <= 1; i++) {
    c.drawArc(brain.deflate(w * .03).shift(Offset(i * w * .05, 0)), 3.6, 1.6,
        false, _s(const Color(0xFFC96F86), w * .014));
  }
  // The lungs, either side, and the heart between them.
  for (final x in [.42, .58]) {
    final r = oval(x, .33, .13, .16);
    c.drawOval(r, _p(const Color(0xFFF4B6C2)));
    c.drawOval(r, ink);
  }
  final h = at(.53, .37), q = w * .045;
  final heart = Path()
    ..moveTo(h.dx, h.dy + q * 1.3)
    ..cubicTo(h.dx - q * 2.2, h.dy - q * .2, h.dx - q, h.dy - q * 1.7, h.dx,
        h.dy - q * .5)
    ..cubicTo(h.dx + q, h.dy - q * 1.7, h.dx + q * 2.2, h.dy - q * .2, h.dx,
        h.dy + q * 1.3);
  c.drawPath(heart, _p(const Color(0xFFD12F2F)));
  c.drawPath(heart, ink);
  // The liver and the stomach, side by side.
  final liver = oval(.43, .45, .24, .055);
  c.drawOval(liver, _p(const Color(0xFF8E4B3A)));
  c.drawOval(liver, ink);
  final stomach = oval(.59, .46, .15, .07);
  c.drawOval(stomach, _p(const Color(0xFFF2B07A)));
  c.drawOval(stomach, ink);
  // The intestines: a long tube folded up.
  final gut = RRect.fromRectAndRadius(
      Rect.fromPoints(at(.36, .535), at(.64, .64)), Radius.circular(w * .07));
  c.drawRRect(gut, _p(const Color(0xFFF0D2B4)));
  c.drawRRect(gut, ink);
  final coil = Path()..moveTo(at(.4, .555).dx, at(0, .555).dy);
  for (var i = 0; i < 4; i++) {
    final y = .555 + i * .022;
    coil
      ..lineTo(at(.6, y).dx, at(0, y).dy)
      ..lineTo(at(.6, y + .011).dx, at(0, y + .011).dy)
      ..lineTo(at(.4, y + .011).dx, at(0, y + .011).dy)
      ..lineTo(at(.4, y + .022).dx, at(0, y + .022).dy);
  }
  c.drawPath(coil, _s(const Color(0xFFC79A6B), w * .016));
  // The kidneys, two beans.
  for (final x in [.4, .6]) {
    final r = oval(x, .525, .07, .035);
    c.drawOval(r, _p(const Color(0xFF9B3B50)));
    c.drawOval(r, ink);
  }
}

void _face(Canvas c, Rect b) {
  Offset at(double x, double y) =>
      Offset(b.left + x * b.width, b.top + y * b.height);
  final w = b.width;
  final ink = _s(Vint.ink, w * .012);
  for (final x in [.13, .87]) {
    final ear = Rect.fromCenter(
        center: at(x, .52), width: w * .12, height: b.height * .16);
    c.drawOval(ear, _p(_skin));
    c.drawOval(ear, ink);
    c.drawOval(ear.deflate(w * .03), _s(_skinDark, w * .01));
  }
  final head = Rect.fromCenter(
      center: at(.5, .53), width: w * .72, height: b.height * .84);
  c.drawOval(head, _p(_skin));
  c.save();
  c.clipPath(Path()..addOval(head.inflate(w * .03)));
  c.drawOval(
      Rect.fromCenter(
          center: at(.5, .1), width: w * .86, height: b.height * .34),
      _p(const Color(0xFF6B4322)));
  c.restore();
  c.drawOval(head, ink);
  for (final x in [.35, .65]) {
    c.drawArc(
        Rect.fromCenter(
            center: at(x, .4), width: w * .16, height: b.height * .06),
        math.pi * 1.1,
        math.pi * .8,
        false,
        _s(const Color(0xFF6B4322), w * .022));
    final eye = Rect.fromCenter(
        center: at(x, .46), width: w * .13, height: b.height * .07);
    c.drawOval(eye, _p(Colors.white));
    c.drawOval(eye, ink);
    c.drawCircle(at(x, .46), w * .028, _p(const Color(0xFF2F5F7F)));
    c.drawCircle(at(x, .46), w * .012, _p(Vint.ink));
    c.drawCircle(
        at(x < .5 ? .3 : .7, .65), w * .055, _p(const Color(0x55E0705A)));
  }
  c.drawPath(
      Path()
        ..moveTo(at(.5, .5).dx, at(0, .5).dy)
        ..lineTo(at(.46, .6).dx, at(0, .6).dy)
        ..lineTo(at(.53, .6).dx, at(0, .6).dy),
      _s(_skinDark, w * .018));
  c.drawArc(
      Rect.fromCenter(
          center: at(.5, .71), width: w * .26, height: b.height * .12),
      .25,
      math.pi - .5,
      false,
      _s(const Color(0xFFB5442E), w * .025));
}

void _compass(Canvas c, Rect b) {
  final o = b.center, r = b.shortestSide * .36;
  c.drawCircle(o, r * 1.06, _p(const Color(0xFFF3D9A4)));
  c.drawCircle(o, r * 1.06, _s(Vint.ink, 3));
  c.drawCircle(o, r * .8, _p(Vint.paperLight));
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4 - math.pi / 2;
    final long = i.isEven ? r : r * .55;
    final tip = o + Offset(math.cos(a), math.sin(a)) * long;
    for (final side in [-1.0, 1.0]) {
      final b0 = o +
          Offset(math.cos(a + side * 1.2), math.sin(a + side * 1.2)) * r * .16;
      c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy)
            ..lineTo(b0.dx, b0.dy)
            ..lineTo(tip.dx, tip.dy)
            ..close(),
          _p(side < 0
              ? (i == 0 ? Vint.red : Vint.blue)
              : (i == 0 ? const Color(0xFF7A2A1C) : const Color(0xFF1F4460))));
    }
  }
  c.drawCircle(o, r * .08, _p(Vint.mustard));
  for (var i = 0; i < 32; i++) {
    final a = i * math.pi / 16;
    final d = Offset(math.cos(a), math.sin(a));
    c.drawLine(o + d * r * (i % 4 == 0 ? .9 : .96), o + d * r * 1.03,
        _s(Vint.ink, i % 4 == 0 ? 2.5 : 1.2));
  }
}

/// An open right hand seen from the back, fingers up.
void _hand(Canvas c, Rect b) {
  Offset at(double x, double y) =>
      Offset(b.left + x * b.width, b.top + y * b.height);
  final w = b.width;
  final ink = _s(Vint.ink, w * .014);
  final wrist = RRect.fromRectAndRadius(
      Rect.fromPoints(at(.4, .88), at(.68, 1.02)), Radius.circular(w * .04));
  c.drawRRect(wrist, _p(_skin));
  c.drawRRect(wrist, ink);
  // The thumb, out to the side.
  c.save();
  c.translate(at(.34, .68).dx, at(0, .68).dy);
  c.rotate(-.75);
  final thumb = RRect.fromRectAndRadius(
      Rect.fromLTWH(-w * .06, -b.height * .34, w * .12, b.height * .36),
      Radius.circular(w * .06));
  c.drawRRect(thumb, _p(_skin));
  c.drawRRect(thumb, ink);
  c.restore();
  // Four fingers, each its own length.
  const xs = [.36, .5, .63, .76], tops = [.14, .07, .14, .28];
  for (var i = 0; i < 4; i++) {
    final f = RRect.fromRectAndRadius(
        Rect.fromPoints(at(xs[i] - .055, tops[i]), at(xs[i] + .055, .6)),
        Radius.circular(w * .055));
    c.drawRRect(f, _p(_skin));
    c.drawRRect(f, ink);
    // The nail, and the two creases of the knuckles.
    final nail = RRect.fromRectAndRadius(
        Rect.fromPoints(
            at(xs[i] - .034, tops[i] + .02), at(xs[i] + .034, tops[i] + .085)),
        Radius.circular(w * .03));
    c.drawRRect(nail, _p(const Color(0xFFFBE3D4)));
    c.drawRRect(nail, _s(_skinDark, w * .008));
    for (final k in [.36, .5]) {
      final y = tops[i] + (.6 - tops[i]) * k;
      c.drawLine(
          at(xs[i] - .03, y), at(xs[i] + .03, y), _s(_skinDark, w * .01));
    }
  }
  final palm = RRect.fromRectAndRadius(
      Rect.fromPoints(at(.29, .5), at(.83, .92)), Radius.circular(w * .1));
  c.drawRRect(palm, _p(_skin));
  c.drawRRect(palm, ink);
  for (var i = 0; i < 4; i++) {
    c.drawArc(
        Rect.fromCenter(
            center: at(xs[i], .56), width: w * .09, height: w * .05),
        math.pi,
        math.pi,
        false,
        _s(_skinDark, w * .01));
  }
}

/// Paints picture [id] in [box].
void paintDiagram(Canvas c, String id, Rect box) {
  switch (id) {
    case 'body':
      paintFigure(c, box);
    case 'hand':
      _hand(c, box);
    case 'organs':
      paintFigure(c, box, bare: true);
      _organs(c, box);
    case 'face':
      _face(c, box);
    case 'world':
      paintWorld(c, box, -1);
    default:
      _compass(c, box);
  }
}

/// Fill in the gaps: one name at a time, out of four.
class LabelsMini extends MiniGame {
  LabelsMini(super.seed, super.ctx) {
    _order = [
      for (var i = 0; i < diagrams.length; i++)
        if (diagrams[i].older == ctx.older) i
    ]..shuffle(rnd);
    _open();
  }

  late final List<int> _order;
  int _turn = 0;
  late Diagram diagram;
  List<int> _todo = []; // the spots still without a name, in the order asked
  final filled = <int>{};
  List<int> options = []; // spots whose names are on offer
  final _tried = <int>{}; // options already found wrong
  int streak = 0, done = 0;
  double _good = 0, _bad = 0, _whole = 0;

  /// What is said about the last name put in, and for how long still.
  String fact = '';
  double _factTime = 0;

  /// After a wrong answer, the place that name really belongs to is shown
  /// for a moment: a mistake teaches something too.
  int shownSpot = -1;
  double _shownTime = 0;
  int _badAt = -1;
  List<Rect> _cards = [];

  String say(String key) =>
      (labelStrings[ctx.lang] ?? labelStrings['ca']!)[key] ?? key;

  /// The spot being asked about, or -1 between one picture and the next.
  int get asked => _todo.isEmpty ? -1 : _todo.first;

  /// Which of [options] is the right one.
  int get answer => options.indexOf(asked);

  void _open() {
    diagram = diagrams[_order[_turn % _order.length]];
    _turn++;
    filled.clear();
    _todo = List.generate(diagram.spots.length, (i) => i)..shuffle(rnd);
    _offer();
  }

  void _offer() {
    _tried.clear();
    if (_todo.isEmpty) return;
    final others = [
      for (var i = 0; i < diagram.spots.length; i++)
        if (i != asked) i
    ]..shuffle(rnd);
    options = [asked, ...others.take(3)]..shuffle(rnd);
  }

  void choose(int i) {
    if (i < 0 || i >= options.length || asked < 0 || _tried.contains(i)) return;
    if (options[i] != asked) {
      streak = 0;
      _tried.add(i);
      _bad = .45;
      _badAt = i;
      shownSpot = options[i];
      _shownTime = 2.2;
      add(-10);
      return;
    }
    // More for a first try, and for several right in a row.
    add((_tried.isEmpty ? 30 : 12) + math.min(streak, 5) * 4);
    if (_tried.isEmpty) streak++;
    fact =
        (labelFacts[ctx.lang] ?? labelFacts['ca']!)[diagram.spots[asked].key] ??
            '';
    _factTime = 5;
    shownSpot = -1;
    filled.add(asked);
    _todo.removeAt(0);
    _good = .35;
    if (_todo.isEmpty) {
      done++;
      add(40);
      _whole = 2.2; // a good look at it whole, and on to the next
    } else {
      _offer();
    }
  }

  @override
  void update(double dt) {
    _good = math.max(0, _good - dt);
    _factTime = math.max(0, _factTime - dt);
    _shownTime = math.max(0, _shownTime - dt);
    _bad = math.max(0, _bad - dt);
    if (_whole > 0) {
      _whole -= dt;
      if (_whole <= 0) _open();
    }
  }

  @override
  void key(String k) {
    final n = int.tryParse(k);
    if (n != null) choose(n - 1);
  }

  @override
  void pointer(String kind, Offset at) {
    if (kind != 'down') return;
    for (var i = 0; i < _cards.length; i++) {
      if (_cards[i].contains(at)) choose(i);
    }
  }

  void _tag(Canvas c, Offset at, String text, Color fill, Color ink,
      {double width = 118}) {
    final r = Rect.fromCenter(center: at, width: width, height: 26);
    card(c, r, fill, radius: 13, edge: 2, drop: 2);
    final tp = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              fontFamily: 'Rubik',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ink)),
      textDirection: TextDirection.ltr,
    )..layout();
    final k = math.min(1.0, (width - 12) / tp.width);
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(k);
    tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
    c.restore();
    tp.dispose();
  }

  @override
  void draw(Canvas c, double w) {
    const h = MiniGame.high;
    paintPaper(c, Size(w, h));
    final wide = w > 640;
    final area = wide
        ? Rect.fromLTWH(10, 54, w * .64 - 20, h - 64)
        : Rect.fromLTWH(10, 54, w - 20, h - 190);
    label(c, say('d_${diagram.id}'), Offset(area.center.dx, 18), 26, Vint.red);
    if (_factTime > 0 && fact.isNotEmpty) {
      // What there is to know about the one just named, where the question
      // was: out of the way of the picture.
      final r = Rect.fromCenter(
          center: Offset(area.center.dx, 43),
          width: math.min(area.width - 8, 640),
          height: 26);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(13)),
          Paint()..color = const Color(0xFFCDE4B5));
      label(c, fact, r.center, 15, Vint.ink,
          font: 'Rubik', weight: FontWeight.w600, maxWidth: r.width - 14);
    } else {
      label(c, say(_whole > 0 ? 'done' : 'ask'), Offset(area.center.dx, 42), 16,
          _whole > 0 ? Vint.green : Vint.inkSoft,
          font: 'Rubik', weight: FontWeight.w600);
    }

    // The picture, with room at its sides for the names that go outside it.
    final out = diagram.spots.any((s) => s.tx != null);
    final side = out ? 150.0 : 8.0;
    final bh = math.max(40.0,
        math.min(area.height - 8, (area.width - side * 2) / diagram.aspect));
    final box = Rect.fromCenter(
        center: area.center, width: bh * diagram.aspect, height: bh);
    paintDiagram(c, diagram.id, box);
    Offset on(double x, double y) =>
        Offset(box.left + x * box.width, box.top + y * box.height);
    for (var i = 0; i < diagram.spots.length; i++) {
      final s = diagram.spots[i];
      final point = on(s.x, s.y);
      final now = i == asked && _whole <= 0;
      final has = filled.contains(i);
      // Where its name goes: at the end of a line, or on the spot itself.
      final tag = s.tx == null
          ? point
          : Offset(s.tx! < .5 ? box.left - side * .52 : box.right + side * .52,
              box.top + s.ty! * box.height);
      if (s.tx != null) {
        c.drawLine(
            point, tag, _s(now ? Vint.red : Vint.inkSoft, now ? 3 : 1.6));
        c.drawCircle(point, now ? 6 : 4, _p(now ? Vint.red : Vint.ink));
      }
      if (now) {
        // The one being asked for: it beats, so the eye goes to it.
        final beat = 1 + .12 * math.sin(clock * 7);
        c.drawCircle(point, 15 * beat, _s(Vint.red, 3.5));
        _tag(c, tag, '?', Vint.mustard, Vint.ink, width: 62 * beat);
      } else if (has) {
        _tag(c, tag, say(s.key), const Color(0xFFCDE4B5), Vint.ink);
      } else {
        _tag(c, tag, '', Vint.paperLight, Vint.ink, width: 62);
      }
      if (i == shownSpot && _shownTime > 0 && !has) {
        // The name just tried belongs here, not where the arrow is.
        c.drawCircle(point, 14, _s(Vint.blue, 3.5));
        _tag(c, tag, say(s.key), const Color(0xFFCFE3F2), Vint.ink);
      }
    }

    // The names on offer, each with its number.
    final n = options.length;
    final panel = wide
        ? Rect.fromLTWH(w * .64, 60, w * .36 - 14, h - 80)
        : Rect.fromLTWH(10, h - 132, w - 20, 126);
    final cols = wide ? 1 : 2;
    final rows = (n / cols).ceil();
    final cw = (panel.width - (cols - 1) * 10) / cols;
    final ch = math.min(74.0, (panel.height - (rows - 1) * 12) / rows);
    _cards = [];
    for (var i = 0; i < n; i++) {
      final wrong = _tried.contains(i);
      final shake = _bad > 0 && i == _badAt ? math.sin(clock * 40) * 5 : 0.0;
      final r = Rect.fromLTWH(panel.left + (i % cols) * (cw + 10) + shake,
          panel.top + (i ~/ cols) * (ch + 12), cw, ch);
      _cards.add(r);
      if (_whole > 0) continue;
      card(c, r, wrong ? const Color(0xFFE9C9BE) : Vint.paperLight, radius: 14);
      final dot = r.centerLeft + Offset(ch * .5, 0);
      c.drawCircle(dot, ch * .3, _p(wrong ? Vint.inkSoft : Vint.blue));
      label(c, '${i + 1}', dot, ch * .36, Vint.paperLight);
      final tp = TextPainter(
        text: TextSpan(
            text: say(diagram.spots[options[i]].key),
            style: TextStyle(
                fontFamily: 'Lilita',
                fontSize: math.min(28, ch * .42),
                color: wrong ? Vint.inkSoft : Vint.ink,
                decoration: wrong ? TextDecoration.lineThrough : null)),
        textDirection: TextDirection.ltr,
      )..layout();
      final room = r.width - ch - 14;
      final k = math.min(1.0, room / tp.width);
      c.save();
      c.translate(r.left + ch + room / 2, r.center.dy);
      c.scale(k);
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
      tp.dispose();
    }
    if (_good > 0) {
      c.drawRect(Rect.fromLTWH(0, 0, w, h),
          _p(const Color(0xFF6B8E4E).withAlpha((70 * _good / .35).round())));
    }
  }
}
