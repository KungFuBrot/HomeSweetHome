/// What to look at and ask when viewing a used house.
///
/// Collected on 27 December 2026 from the checklists of Finanztip, Dr. Klein and Haus & Grund
/// Bayern. The duties come from the law itself, see "Viewing a house" in docs/technical.md.
library;

import 'texts.dart';

class ViewingPoint {
  const ViewingPoint(this.id, this.text, {this.why, this.important = false});

  /// Ticks are saved under it, so it stays the same when the text changes.
  final String id;
  final String text;

  /// Why it matters or what to look for.
  final String? why;

  /// Can cost a lot of money or spoil the purchase.
  final bool important;
}

typedef ViewingPart = ({String title, List<ViewingPoint> points});

/// The whole list, in the order of a visit.
List<ViewingPart> viewingList(Texts t) => [
  (
    title: t('Vor dem Termin', 'Before the visit'),
    points: [
      ViewingPoint('papers', t('Exposé, Grundriss und Energieausweis vorab schicken lassen.', 'Have the brochure, floor plan and energy certificate sent in advance.')),
      ViewingPoint('daylight', t('Bei Tageslicht hingehen und mindestens eine Stunde einplanen.', 'Go in daylight and allow at least an hour.')),
      ViewingPoint('tools', t('Zollstock, Taschenlampe und die Maße eurer großen Möbel mitnehmen.', 'Take a folding rule, a torch and the size of your large furniture.')),
      ViewingPoint('photos', t('Fragen, ob ihr fotografieren dürft.', 'Ask whether you may take photos.')),
    ],
  ),
  (
    title: t('Lage', 'Surroundings'),
    points: [
      ViewingPoint(
        'flood',
        t('Stand bei Hochwasser oder Starkregen schon einmal Wasser im Haus?', 'Has there ever been water in the house after a flood or heavy rain?'),
        why: t('Fragt vor dem Kauf eine Versicherung nach dem Elementarschutz für diese Adresse. Ohne ihn zahlt die Gebäudeversicherung solche Schäden meist nicht, und für manche Häuser ist er teuer oder nicht zu bekommen.', 'Before buying, ask an insurer about natural hazard cover (Elementarschutz) for this address. Without it, building insurance usually does not pay for such damage, and for some houses it is expensive or not available.'),
        important: true,
      ),
      ViewingPoint('noise', t('Straße, Bahn, Flugzeuge, Betriebe: Wie laut ist es?', 'Road, railway, aircraft, businesses: how loud is it?'), why: t('Kommt auch abends und am Wochenende vorbei.', 'Come by in the evening and at the weekend too.')),
      ViewingPoint('ways', t('Wege zu Arbeit, Kita, Schule, Einkauf und Bus ausprobieren.', 'Try the ways to work, daycare, school, shops and bus.')),
      ViewingPoint('around', t('Was darf nebenan gebaut werden?', 'What may be built next door?'), why: t('Das steht im Bebauungsplan. Den zeigt die Gemeinde.', 'It is in the development plan (Bebauungsplan), which the municipality will show you.')),
      ViewingPoint('internet', t('Welcher Internetanschluss liegt im Haus, und gibt es Handyempfang?', 'Which internet connection does the house have, and is there mobile reception?')),
    ],
  ),
  (
    title: t('Außen und Dach', 'Outside and roof'),
    points: [
      ViewingPoint(
        'roof',
        t('Wie alt ist das Dach, ist es dicht und gedämmt?', 'How old is the roof, is it tight and insulated?'),
        why: t('Geht selbst auf den Dachboden. Fehlt die Dämmung an Dach oder oberster Decke, müssen Käufer sie oft innerhalb von zwei Jahren nachholen.', 'Go up to the attic yourselves. If roof or top ceiling lack insulation, buyers often have to add it within two years.'),
        important: true,
      ),
      ViewingPoint(
        'cracks',
        t('Gibt es Risse in Fassade, Wänden oder Decken?', 'Are there cracks in the façade, walls or ceilings?'),
        why: t('Große, schräge oder frisch verputzte Risse sollte ein Sachverständiger ansehen.', 'Large, slanting or freshly plastered cracks should be seen by a surveyor.'),
        important: true,
      ),
      ViewingPoint('wood', t('Dachstuhl und Balken: Löcher, Holzmehl oder weiche Stellen?', 'Roof timbers and beams: holes, wood dust or soft spots?'), why: t('Das deutet auf Holzwurm oder Hausschwamm hin.', 'They point to woodworm or dry rot.')),
      ViewingPoint('windows', t('Wie alt sind Fenster und Türen, und schließen sie dicht?', 'How old are windows and doors, and do they close tightly?')),
      ViewingPoint('gutters', t('Sind Regenrinnen und Fallrohre dicht, und läuft das Wasser vom Haus weg?', 'Are gutters and downpipes tight, and does the water run away from the house?')),
      ViewingPoint('parking', t('Garage, Stellplatz, Zaun und Garten: Was gehört dazu, und in welchem Zustand ist es?', 'Garage, parking space, fence and garden: what is included, and in what condition is it?')),
    ],
  ),
  (
    title: t('Keller und Feuchtigkeit', 'Cellar and damp'),
    points: [
      ViewingPoint(
        'damp',
        t('Riecht es muffig? Gibt es Flecken, abblätternde Farbe oder weißen Belag an den Wänden?', 'Does it smell musty? Are there stains, flaking paint or white deposits on the walls?'),
        why: t('Einen feuchten Keller trocken zu bekommen, ist aufwendig und teuer.', 'Getting a damp cellar dry takes a lot of work and money.'),
        important: true,
      ),
      ViewingPoint('paint', t('Ist etwas frisch gestrichen? Fragt nach dem Grund.', 'Is anything freshly painted? Ask why.'), why: t('Farbe kann Feuchtigkeit und Schimmel verdecken.', 'Paint can hide damp and mould.')),
      ViewingPoint('mould', t('Zimmerecken, Fensterränder und Außenwände hinter Möbeln auf Schimmel ansehen.', 'Look for mould in corners, around windows and on outer walls behind furniture.')),
      ViewingPoint('drains', t('Wie alt sind die Abwasserrohre, und gibt es einen Schutz gegen Rückstau?', 'How old are the drains, and is there protection against backflow?'), why: t('Rohre unter dem Haus lassen sich mit einer Kamera prüfen.', 'Pipes under the house can be checked with a camera.')),
    ],
  ),
  (
    title: t('Heizung und Energie', 'Heating and energy'),
    points: [
      ViewingPoint(
        'heating',
        t('Womit wird geheizt, wie alt ist die Heizung, und wann war die letzte Wartung?', 'What is the heating run on, how old is it, and when was it last serviced?'),
        why: t('Lasst euch das Wartungsprotokoll zeigen und plant bei einer alten Heizung Geld für eine neue ein.', 'Ask to see the service report, and set money aside for a new heating if this one is old.'),
        important: true,
      ),
      ViewingPoint(
        'energy',
        t('Energieausweis und die letzten Heizkostenabrechnungen zeigen lassen.', 'Ask to see the energy certificate and the latest heating bills.'),
        why: t('Der Ausweis muss spätestens bei der Besichtigung vorliegen. Bei Klasse F, G oder H kann der Förderkredit „Jung kauft Alt“ passen.', 'The certificate has to be shown at the viewing at the latest. With class F, G or H the subsidised loan “Jung kauft Alt” may fit.'),
        important: true,
      ),
      ViewingPoint('warmpipes', t('Sind Heizungs- und Warmwasserrohre im Keller gedämmt?', 'Are heating and hot water pipes in the cellar insulated?'), why: t('Auch das müssen Käufer oft innerhalb von zwei Jahren nachholen.', 'This too often has to be done by buyers within two years.')),
      ViewingPoint('oil', t('Gibt es einen Öltank? Wie alt ist er, und wann wurde er geprüft?', 'Is there an oil tank? How old is it, and when was it inspected?')),
    ],
  ),
  (
    title: t('Strom und Wasser', 'Electricity and water'),
    points: [
      ViewingPoint(
        'electrics',
        t('Wie alt sind die Stromleitungen? Gibt es FI-Schalter und genug Sicherungen?', 'How old is the wiring? Are there residual-current devices (FI-Schalter) and enough fuses?'),
        why: t('Seht euch den Sicherungskasten an. Neue Leitungen bedeuten offene Wände im ganzen Haus.', 'Look at the fuse box. New wiring means open walls in the whole house.'),
        important: true,
      ),
      ViewingPoint(
        'lead',
        t('Woraus sind die Wasserrohre, und wann wurden sie erneuert?', 'What are the water pipes made of, and when were they renewed?'),
        why: t('In Häusern von vor 1973 können noch Bleirohre liegen. Sie sind seit Januar 2026 verboten und müssen ersetzt oder stillgelegt werden.', 'Houses from before 1973 can still have lead pipes. They have been banned since January 2026 and must be replaced or shut off.'),
        important: true,
      ),
      ViewingPoint('taps', t('Wasserhähne aufdrehen: Kommt genug Wasser, und läuft es gut ab?', 'Turn on the taps: is there enough water, and does it drain well?')),
    ],
  ),
  (
    title: t('Innenräume', 'Inside'),
    points: [
      ViewingPoint(
        'asbestos',
        t('Baubeginn vor November 1993: Kann irgendwo Asbest stecken?', 'Building started before November 1993: could there be asbestos anywhere?'),
        why: t('Zum Beispiel in Dach- und Fassadenplatten, Bodenbelägen, Fliesenkleber oder Putz. Es macht Umbauten teurer.', 'For example in roof and façade panels, floor coverings, tile adhesive or plaster. It makes alterations more expensive.'),
        important: true,
      ),
      ViewingPoint('layout', t('Passt der Grundriss zu eurem Alltag, und welche Wände sind tragend?', 'Does the layout suit your daily life, and which walls are load-bearing?')),
      ViewingPoint('area', t('Stimmt die Wohnfläche? Messt Räume mit Schrägen nach.', 'Is the living space right? Measure rooms with sloping ceilings.'), why: t('Kellerräume zählen meist nicht zur Wohnfläche, Flächen unter Schrägen nur zum Teil.', 'Cellar rooms usually do not count as living space, areas under slopes only in part.')),
      ViewingPoint('bath', t('Wie alt sind Bad und Küche, und bleibt die Küche im Haus?', 'How old are bathroom and kitchen, and does the kitchen stay?')),
      ViewingPoint('quiet', t('Fenster schließen und hinhören: Straße, Nachbarn, Schritte von oben?', 'Close the windows and listen: road, neighbours, steps from above?')),
    ],
  ),
  (
    title: t('Fragen an die Verkäufer', 'Questions for the sellers'),
    points: [
      ViewingPoint(
        'defects',
        t('Welche Mängel und früheren Schäden sind bekannt?', 'Which defects and earlier damage are known?'),
        why: t('Lasst euch die Antwort schriftlich geben. Gebrauchte Häuser werden meist ohne Gewährleistung verkauft.', 'Get the answer in writing. Used houses are mostly sold without warranty.'),
        important: true,
      ),
      ViewingPoint(
        'repairs',
        t('Was wurde wann erneuert? Lasst euch die Rechnungen zeigen.', 'What was renewed, and when? Ask to see the invoices.'),
        why: t('Dach, Fenster, Heizung, Leitungen und Bad sind die größten Posten.', 'Roof, windows, heating, pipes and bathroom are the largest items.'),
        important: true,
      ),
      ViewingPoint('reason', t('Warum wird verkauft, und seit wann wird das Haus angeboten?', 'Why is it being sold, and how long has it been on offer?')),
      ViewingPoint('empty', t('Wohnt noch jemand im Haus, und wann wird es frei?', 'Does anyone still live in the house, and when will it be empty?'), why: t('Ein Mietvertrag läuft nach dem Kauf mit euch weiter.', 'A tenancy continues with you after the purchase.')),
      ViewingPoint('costs', t('Was kosten Grundsteuer, Versicherung, Wasser und Müll im Jahr?', 'What do property tax, insurance, water and waste cost per year?')),
    ],
  ),
  (
    title: t('Papiere und Rechte', 'Papers and rights'),
    points: [
      ViewingPoint(
        'register',
        t('Grundbuchauszug: Haben andere ein Wegerecht, Wohnrecht oder sonstige Rechte?', 'Land register extract: does anyone else have a right of way, a right to live there or other rights?'),
        why: t('Solche Rechte können nach dem Kauf weiter gelten.', 'Such rights can continue after the purchase.'),
        important: true,
      ),
      ViewingPoint(
        'permits',
        t('Sind Anbau, Dachausbau und Garage genehmigt?', 'Do extension, attic conversion and garage have a permit?'),
        why: t('Lasst euch die Bauunterlagen zeigen. Fehlt eine Genehmigung, kann das Bauamt auch von neuen Eigentümern den Rückbau verlangen.', 'Ask to see the building papers. If a permit is missing, the authority can demand removal from new owners too.'),
        important: true,
      ),
      ViewingPoint('burdens', t('Bei Gemeinde oder Landkreis nach Baulasten und Altlasten fragen.', 'Ask the municipality or district about building obligations (Baulasten) and contaminated soil.'), why: t('Beides steht nicht im Grundbuch.', 'Neither is in the land register.')),
      ViewingPoint('charges', t('Sind alle Beiträge für Straße und Anschlüsse bezahlt?', 'Have all charges for the road and connections been paid?')),
      ViewingPoint('monument', t('Steht das Haus unter Denkmalschutz, oder gehört das Grundstück jemand anderem (Erbbaurecht)?', 'Is the house a listed building, or does the land belong to someone else (Erbbaurecht)?'), why: t('Was ein Erbbaurecht bedeutet, steht unter „Tipps“.', 'What a ground lease means is explained under “Tips”.')),
    ],
  ),
  (
    title: t('Bevor ihr zusagt', 'Before you say yes'),
    points: [
      ViewingPoint(
        'expert',
        t('Ein zweites Mal hingehen, mit einem Bausachverständigen.', 'Go a second time, with a building surveyor.'),
        why: t('Das kostet einige Hundert Euro. Gefundene Mängel helfen auch beim Verhandeln.', 'It costs a few hundred euros. Defects that are found also help when negotiating.'),
        important: true,
      ),
      ViewingPoint('estimate', t('Kosten der nötigen Arbeiten schätzen lassen und hier in der App beim Haus eintragen.', 'Have the cost of the necessary work estimated and enter it for the house in this app.'), why: t('Dann seht ihr, ob das Haus noch ins Budget passt.', 'Then you see whether the house still fits your budget.')),
    ],
  ),
];
