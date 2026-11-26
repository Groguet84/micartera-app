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

/// Lo que el usuario escribe en un campo de importe -> texto para la API, o null si no es válido.
/// Acepta "1234,5", "1234.50", "1.234,56" y "-20". Como mucho [decimales] decimales.
String? leerImporte(String texto, {int decimales = 2}) {
  var t = texto.trim().replaceAll(' ', '').replaceAll('€', '');
  final negativo = t.startsWith('-');
  if (negativo) t = t.substring(1);
  if (t.contains(',')) {
    // La coma es el decimal y los puntos separan miles
    t = t.replaceAll('.', '').replaceAll(',', '.');
  } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(t)) {
    t = t.replaceAll('.', ''); // "1.234" son mil doscientos treinta y cuatro
  }
  final valido = RegExp('^\\d+(\\.\\d{1,$decimales})?\$').hasMatch(t);
  if (!valido) return null;
  return negativo && RegExp(r'[1-9]').hasMatch(t) ? '-$t' : t;
}

/// Suma importes exactos con 2 decimales: ["10.10", "-0.05"] -> "10.05".
String sumarImportes(Iterable<String> importes) {
  var centimos = BigInt.zero;
  for (final i in importes) {
    final negativo = i.startsWith('-');
    final partes = (negativo ? i.substring(1) : i).split('.');
    final valor = BigInt.parse(partes[0] + (partes.length > 1 ? partes[1] : '').padRight(2, '0').substring(0, 2));
    centimos += negativo ? -valor : valor;
  }
  final texto = centimos.abs().toString().padLeft(3, '0');
  return '${centimos.isNegative ? '-' : ''}${texto.substring(0, texto.length - 2)}.${texto.substring(texto.length - 2)}';
}

const _diasSemana = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

/// "Martes, 24 de noviembre" (con el año si no es [hoy]'s).
String nombreDia(DateTime dia, {DateTime? hoy}) {
  final referencia = hoy ?? DateTime.now();
  final texto = '${_diasSemana[dia.weekday - 1]}, ${dia.day} de ${nombresMes[dia.month - 1]}'
      '${dia.year == referencia.year ? '' : ' de ${dia.year}'}';
  return '${texto[0].toUpperCase()}${texto.substring(1)}';
}

/// "24/11/2026"
String fechaCorta(DateTime f) =>
    '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

/// Precio de una moneda: 2 decimales si vale 1 € o más; si no, todos los que traiga ("0,000012").
String precioCripto(String precio) => '${numero(precio, decimales: aDouble(precio).abs() >= 1 ? 2 : null)} €';
