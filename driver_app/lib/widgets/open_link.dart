import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens Google Maps, the phone or another app. Shows [error] if that doesn't work.
Future<void> openLink(BuildContext context, Uri address, String error) async {
  var opened = false;
  try {
    opened = await launchUrl(address, mode: .externalApplication);
  } on PlatformException {
    // No app on this phone can open it.
  }
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
}

const googleMapsError = "Couldn't open Google Maps.";
