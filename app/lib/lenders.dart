/// Where to ask for a loan apart from the banks nearby. Alphabetical, without ratings or commission.
/// All addresses were opened on 26 December 2026.
library;

import 'texts.dart';

class Lender {
  const Lender(this.name, this.url, [this.about]);

  final String name, url;
  final String Function(Texts t)? about;
}

/// Intermediaries ask many banks at once and are paid by the bank that gets the contract.
const brokers = [
  Lender('Baufi24', 'https://www.baufi24.de/'),
  Lender('Check24', 'https://www.check24.de/baufinanzierung/'),
  Lender('Dr. Klein', 'https://www.drklein.de/baufinanzierung.html'),
  Lender('Hüttig & Rompf', 'https://www.huettig-rompf.de/'),
  Lender('Interhyp', 'https://www.interhyp.de/'),
];

const nationwide = [
  Lender('DKB', 'https://www.dkb.de/privatkunden/baufinanzierung'),
  Lender('ING', 'https://www.ing.de/baufinanzierung/'),
  Lender('LBS', 'https://www.lbs.de/'),
  Lender('Schwäbisch Hall', 'https://www.schwaebisch-hall.de/'),
  Lender('Wüstenrot', 'https://www.wuestenrot.de/'),
];

final kfwLoans = [
  Lender('KfW 308 · Jung kauft Alt', 'https://www.kfw.de/308', (t) => t('Familien mit Kind, Haus der Energieklasse F, G oder H, das saniert wird', 'Families with a child, house in energy class F, G or H that gets renovated')),
  Lender('KfW 124 · Wohneigentumsprogramm', 'https://www.kfw.de/124', (t) => t('Kauf oder Bau, um selbst darin zu wohnen', 'Buying or building to live there yourselves')),
  Lender('KfW 300 · Wohneigentum für Familien', 'https://www.kfw.de/300', (t) => t('Klimafreundlicher Neubau für Familien mit Kind', 'Climate-friendly new house for families with a child')),
  Lender('KfW 297 · Klimafreundlicher Neubau', 'https://www.kfw.de/297', (t) => t('Neubau oder Erstkauf ohne Einkommensgrenze', 'New building or first purchase')),
];

/// The development bank of each state. Many have loans of their own for families.
const stateBanks = <String, Lender>{
  'BW': Lender('L-Bank', 'https://www.l-bank.de/'),
  'BY': Lender('BayernLabo', 'https://bayernlabo.de/'),
  'BE': Lender('Investitionsbank Berlin (IBB)', 'https://www.ibb.de/'),
  'BB': Lender('Investitionsbank des Landes Brandenburg (ILB)', 'https://www.ilb.de/'),
  'HB': Lender('Bremer Aufbau-Bank (BAB)', 'https://www.bab-bremen.de/'),
  'HH': Lender('Hamburgische Investitions- und Förderbank (IFB)', 'https://www.ifbhh.de/'),
  'HE': Lender('WIBank', 'https://www.wibank.de/'),
  'MV': Lender('Landesförderinstitut Mecklenburg-Vorpommern (LFI)', 'https://www.lfi-mv.de/'),
  'NI': Lender('NBank', 'https://www.nbank.de/'),
  'NW': Lender('NRW.BANK', 'https://www.nrwbank.de/'),
  'RP': Lender('Investitions- und Strukturbank Rheinland-Pfalz (ISB)', 'https://isb.rlp.de/'),
  'SL': Lender('Saarländische Investitionskreditbank (SIKB)', 'https://www.sikb.de/'),
  'SN': Lender('Sächsische Aufbaubank (SAB)', 'https://www.sab.sachsen.de/'),
  'ST': Lender('Investitionsbank Sachsen-Anhalt', 'https://www.ib-sachsen-anhalt.de/'),
  'SH': Lender('Investitionsbank Schleswig-Holstein (IB.SH)', 'https://www.ib-sh.de/'),
  'TH': Lender('Thüringer Aufbaubank', 'https://www.aufbaubank.de/'),
};

final advice = [
  Lender('Verbraucherzentrale', 'https://www.verbraucherzentrale.de/wissen/geld-versicherungen/bau-und-immobilienfinanzierung', (t) => t('Unabhängige Beratung gegen Gebühr, vor der Unterschrift', 'Independent advice for a fee, before you sign')),
  Lender('Stiftung Warentest', 'https://www.test.de/Bauzinsen-aktuell-5294522-0/', (t) => t('Zinsvergleich vieler Banken und Vermittler', 'Interest of many banks and intermediaries compared')),
  Lender('Vermittlerregister', 'https://www.vermittlerregister.info/', (t) => t('Hier muss jeder Vermittler eingetragen sein', 'Every intermediary has to be listed here')),
];
