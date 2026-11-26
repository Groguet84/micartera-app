// Formato en español de importes y fechas. Los importes llegan de la API como
// texto exacto ("1234.50") y se formatean sin pasar por double, para no perder céntimos.

const nombresMes = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

/// "1234.5" -> "1.234,50 €". Con [signo], los positivos llevan "+".
String euros(String importe, {bool signo = false}) => '${numero(importe, signo: signo)} €';

/// "1234.5" -> "1.234,50". Con [decimales] null conserva los que traiga ("0.00012" -> "0,00012").
String numero(String valor, {int? decimales = 2, bool signo = false}) {
  final partes = RegExp(r'^([+-]?)(\d*)(?:\.(\d*))?$').firstMatch(valor.trim());
  if (partes == null) return valor;
  final negativo = partes[1] == '-';
  var entera = partes[2]!.isEmpty ? '0' : partes[2]!;
  var decimal = partes[3] ?? '';

  if (decimales != null) {
    // Con enteros grandes: se toma una cifra de más, se suma 5 y se quita (redondeo hacia arriba)
    final escalado = BigInt.parse(entera + decimal.padRight(decimales + 1, '0').substring(0, decimales + 1));
    final cifras = ((escalado + BigInt.from(5)) ~/ BigInt.from(10)).toString().padLeft(decimales + 1, '0');
    entera = cifras.substring(0, cifras.length - decimales);
    decimal = cifras.substring(cifras.length - decimales);
  }
  entera = entera.replaceFirst(RegExp(r'^0+(?=\d)'), '');

  final grupos = StringBuffer();
  for (var i = 0; i < entera.length; i++) {
    if (i > 0 && (entera.length - i) % 3 == 0) grupos.write('.');
    grupos.write(entera[i]);
  }
  final esCero = RegExp(r'^0*$').hasMatch(entera + decimal);
  final prefijo = esCero ? '' : (negativo ? '-' : (signo ? '+' : ''));
  return '$prefijo$grupos${decimal.isEmpty ? '' : ',$decimal'}';
}

/// El importe como número, solo para dibujar (nunca para calcular dinero).
double aDouble(String importe) => double.tryParse(importe) ?? 0;

/// "noviembre de 2026"
String nombreMes(DateTime mes) => '${nombresMes[mes.month - 1]} de ${mes.year}';

/// "2026-11", como lo espera la API.
String mesApi(DateTime mes) => '${mes.year}-${mes.month.toString().padLeft(2, '0')}';

/// "2026-11-05", como lo espera la API.
String fechaApi(DateTime f) => '${mesApi(f)}-${f.day.toString().padLeft(2, '0')}';
