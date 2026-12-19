import 'dart:io';

import 'package:serverpod/serverpod.dart' show FlutterRoute;
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_auth_idp_server/providers/anonymous.dart';
import 'package:serverpod_cloud_storage/serverpod_cloud_storage.dart';

import 'src/generated/serverpod.dart';

/// The starting point of the Serverpod server.
void run(List<String> args) async {
  // Initialize Serverpod. The generated Serverpod class is already connected
  // with your project's generated code.
  final pod = Serverpod(args);

  // Initialize authentication services for the server.
  // Token managers will be used to validate and issue authentication keys,
  // and the identity providers will be the authentication options available for users.
  pod.initializeAuthServices(
    tokenManagerBuilders: [
      // Use JWT for authentication keys towards the server.
      JwtConfigFromPasswords(),
    ],
    identityProviderBuilders: [
      // Guests only: one tap and no email, so anyone can join in a demo.
      // All players in a hall may share one internet address.
      const AnonymousIdpConfig(
        perIpAddressRateLimit: RateLimit(
          maxAttempts: 300,
          timeframe: Duration(hours: 1),
        ),
      ),
    ],
  );

  // Configure cloud storage.
  // This setup works with Serverpod Cloud without extra configuration.
  // If you want to use a custom provider for cloud storage, replace these
  // with your preferred provider.
  pod.addCloudStorage(
    await ServerpodCloudProvider.private(
      fallback: () => DatabaseCloudStorage('private'),
    ),
  );
  pod.addCloudStorage(
    await ServerpodCloudProvider.public(
      fallback: () => DatabaseCloudStorage('public'),
    ),
  );

  // Serve the web portal on port 8082 (https://lensvaani.serverpod.space/).
  final webDir = Directory('web/app');
  if (webDir.existsSync()) {
    pod.webServer.addRoute(FlutterRoute(webDir));
  }

  // Start the server.
  await pod.start();
}
