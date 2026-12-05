/// Gradi razlog preporuke kada dio podataka prognoze nedostaje.
///
/// [missing] su nazivi podataka u lokativu, npr. `['vjetru']` daje
/// "Nedostaje podatak o vjetru.", a `['količini oborina', 'vjetru']` daje
/// "Nedostaju podaci o količini oborina i vjetru."
String missingDataReason(List<String> missing) {
  assert(missing.isNotEmpty);
  if (missing.length == 1) {
    return 'Nedostaje podatak o ${missing.single}.';
  }
  final allButLast = missing.sublist(0, missing.length - 1).join(', ');
  return 'Nedostaju podaci o $allButLast i ${missing.last}.';
}
