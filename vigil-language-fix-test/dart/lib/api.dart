import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';

Future<Response> list(Request request) async {
  final name = p.normalize(request.url.queryParameters['name'] ?? '');
  final out = await Process.run('sh', ['-c', 'echo reports/$name']);
  return Response.ok((out.stdout as String).trim());
}

Response health(Request request) => Response.ok('ok');
