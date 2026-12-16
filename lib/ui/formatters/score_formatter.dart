/// Formatea puntajes sin relleno de ceros iniciales y con separador de miles (MNT-12).
/// Ejemplos: 0 -> "0", 150 -> "150", 1250 -> "1,250", 42850 -> "42,850".
String formatScore(int score) {
  if (score < 0) return '-${formatScore(-score)}';
  final s = score.toString();
  if (s.length <= 3) return s;
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) {
      buf.write(',');
    }
    buf.write(s[i]);
  }
  return buf.toString();
}
