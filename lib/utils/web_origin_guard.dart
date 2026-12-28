import 'web_origin_guard_stub.dart'
    if (dart.library.js_interop) 'web_origin_guard_web.dart' as impl;

void normalizeLoopbackOriginIfWeb() => impl.normalizeLoopbackOrigin();
