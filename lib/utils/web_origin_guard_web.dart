import 'package:web/web.dart' as web;

void normalizeLoopbackOrigin() {
  final loc = web.window.location;
  if (loc.hostname == '127.0.0.1') {
    final port = loc.port.isNotEmpty ? ':${loc.port}' : '';
    final target = '${loc.protocol}//localhost$port${loc.pathname}${loc.search}${loc.hash}';
    loc.replace(target);
  }
}
