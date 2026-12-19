typedef RosterEntry = ({String lastName, String firstName});

final _separators = RegExp(r'[;,\t]');
final _numbering = RegExp(r'^\s*\d+\s*[.)\-–]?\s+');

/// Reads a pasted class list, one student per line: "DIOP Awa", "Diop;Awa",
/// "1. NDIAYE Moussa"… Capital letters mark the last name; without them, the
/// first word is the last name.
List<RosterEntry> parseRoster(String text) {
  final students = <RosterEntry>[];
  for (final raw in text.split('\n')) {
    final line = raw.replaceFirst(_numbering, '').trim();
    if (line.isEmpty) continue;

    final cells = [
      for (final cell in line.split(_separators))
        if (cell.trim().isNotEmpty) cell.trim(),
    ];
    if (cells.length > 1) {
      students.add((lastName: cells[0], firstName: cells[1]));
      continue;
    }

    final words = line.split(RegExp(r'\s+'));
    if (words.length < 2) continue;
    final capitals = words.takeWhile(_isCapitals).length;
    final split = capitals == 0 || capitals == words.length ? 1 : capitals;
    students.add((
      lastName: words.take(split).join(' '),
      firstName: words.skip(split).join(' '),
    ));
  }
  return students;
}

bool _isCapitals(String word) =>
    word.length > 1 && word == word.toUpperCase() && word != word.toLowerCase();
