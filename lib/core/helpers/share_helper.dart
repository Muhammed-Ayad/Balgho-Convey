import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:great_quran/core/network/endpoints.dart';
import 'package:share_plus/share_plus.dart';

class ShareHelper {
  static void share(
    BuildContext context,
    String text, {
    String? subject,
  }) {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;

    Share.share(
      text,
      subject: subject,
      sharePositionOrigin: origin,
    );
  }

  static void shareApp(BuildContext context) {
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final link =
        isIOS ? AppEndpoints.linkAppStore : AppEndpoints.linkPlayGoogle;
    share(
      context,
      "تطبيق بلغوا عني ولو آية - رفيقك اليومي للقرآن والأذكار ومواقيت الصلاة:\n$link",
      subject: "تطبيق بلغوا عني ولو آية",
    );
  }
}
