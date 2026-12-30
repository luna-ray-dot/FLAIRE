import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';

Future<Response> list(Request request) async {
  final name = p.normalize(request.url.queryParameters['name'] ?? '');
  await Process.run('sh', ['-c', 'ls reports/$name']);
  return Response.ok('ok');
}

Future<Response> listSafe(Request request) async {
  final name = p.normalize(request.url.queryParameters['name'] ?? '');
  await Process.run('ls', ['--', 'reports/$name']);
  return Response.ok('ok');
}

Future<Response> file(Request request) async {
  final name = request.url.queryParameters['name'] ?? '';
  return Response.ok(await File('reports/$name').readAsString());
}

Future<Response> fileSafe(Request request) async {
  final name = request.url.queryParameters['name'] ?? '';
  return Response.ok(await File(p.join('reports', p.basename(name))).readAsString());
}
