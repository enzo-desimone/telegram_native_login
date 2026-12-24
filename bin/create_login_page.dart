import 'dart:io';
import 'dart:isolate';

const _usage = '''
Creates the page that logs users in on Windows and Linux.

Usage: dart run telegram_native_login:create_login_page [directory]

The directory defaults to "web". Run the command again after upgrading the
plugin: it updates telegram-login.js, and keeps the telegram-login.html that you
customized.''';

Future<void> main(List<String> arguments) async {
  if (arguments.length > 1 || arguments.any((a) => a.startsWith('-'))) {
    stdout.writeln(_usage);
    exitCode = arguments.any({'-h', '--help'}.contains) ? 0 : 64;
    return;
  }

  final source = await Isolate.resolvePackageUri(
    Uri.parse('package:telegram_native_login/src/platform/desktop/page/'),
  );
  final target = Directory(arguments.firstOrNull ?? 'web');
  await target.create(recursive: true);

  for (final (name, isYours) in [
    ('telegram-login.html', true),
    ('telegram-login.js', false),
  ]) {
    final file = File.fromUri(target.uri.resolve(name));
    if (isYours && file.existsSync()) {
      stdout.writeln('Kept    ${file.path}');
    } else {
      await File.fromUri(source!.resolve(name)).copy(file.path);
      stdout.writeln('Written ${file.path}');
    }
  }
}
