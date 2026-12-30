import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';

Future<Response> list(Request request) async {
  final name = p
      .normalize(request.url.queryParameters['name'] ?? '')
      .replaceFirst(RegExp(r'^/+'), '');
  if (name.startsWith('/') || name == '..' || name.startsWith('../')) {
    return Response(400, body: 'invalid name');
  }
  return Response.ok('reports/$name');
}

Response health(Request request) => Response.ok('ok');
