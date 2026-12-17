// Copyright (c) 2026 Koopa
// SPDX-License-Identifier: MIT

import 'package:url_launcher/url_launcher.dart';

/// Seam over platform URL launching so UI widgets never import `url_launcher`.
abstract class ExternalLinkService {
  Future<bool> openExternal(String url);
}

class UrlLauncherExternalLinkService implements ExternalLinkService {
  const UrlLauncherExternalLinkService();

  @override
  Future<bool> openExternal(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
      return false;
    }
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
