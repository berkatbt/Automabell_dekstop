// Minimal static file server for the Flutter web build (no external deps).
// Usage: serve_web.exe [port]   (default 8080)   serves ./build/web
import 'dart:io';

Future<void> main(List<String> args) async {
  final root = Directory('build/web').absolute;
  final port = args.isNotEmpty ? int.tryParse(args[0]) ?? 8080 : 8080;

  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('automaBELL preview serving ${root.path} at http://127.0.0.1:$port');

  await for (final req in server) {
    try {
      final rawPath = req.uri.path == '/' ? '/index.html' : req.uri.path;
      final decoded = Uri.decodeComponent(rawPath);
      final file = File('${root.path}$decoded');

      // Prevent path traversal outside the web root.
      if (!file.path.startsWith(root.path)) {
        req.response.statusCode = HttpStatus.forbidden;
        await req.response.close();
        continue;
      }

      if (await file.exists()) {
        req.response.headers.contentType = _contentTypeFor(file.path);
        req.response.headers.set('Cache-Control', 'no-store');
        await req.response.addStream(file.openRead());
        await req.response.close();
      } else {
        // SPA fallback: unknown routes get index.html.
        final index = File('${root.path}/index.html');
        if (await index.exists()) {
          req.response.headers.contentType = ContentType.html;
          await req.response.addStream(index.openRead());
          await req.response.close();
        } else {
          req.response.statusCode = HttpStatus.notFound;
          await req.response.close();
        }
      }
    } catch (e) {
      try {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      } catch (_) {}
    }
  }
}

ContentType _contentTypeFor(String path) {
  final ext = path.split('.').last.toLowerCase();
  switch (ext) {
    case 'html':
      return ContentType.html;
    case 'js':
      return ContentType('application', 'javascript');
    case 'json':
      return ContentType.json;
    case 'css':
      return ContentType('text', 'css');
    case 'png':
      return ContentType('image', 'png');
    case 'jpg':
    case 'jpeg':
      return ContentType('image', 'jpeg');
    case 'gif':
      return ContentType('image', 'gif');
    case 'svg':
      return ContentType('image', 'svg+xml');
    case 'wasm':
      return ContentType('application', 'wasm');
    case 'otf':
      return ContentType('font', 'otf');
    case 'ttf':
      return ContentType('font', 'ttf');
    case 'woff':
      return ContentType('font', 'woff');
    case 'woff2':
      return ContentType('font', 'woff2');
    case 'ico':
      return ContentType('image', 'x-icon');
    default:
      return ContentType.binary;
  }
}
