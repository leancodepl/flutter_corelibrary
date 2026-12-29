import 'dart:convert';

import 'package:leancode_force_update/data/contracts/contracts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:version/version.dart';

class const ForceUpdateResult({
  required final Version versionAtTimeOfRequest,
  required final VersionSupportResultDTO conclusion,
}) {
  new fromJson(Map<String, dynamic> json)
    : this(
        versionAtTimeOfRequest: Version.parse(
          json['versionAtTimeOfRequest'] as String,
        ),
        conclusion: VersionSupportResultDTO.values[json['conclusion'] as int],
      );

  Map<String, dynamic> toJson() => {
    'versionAtTimeOfRequest': versionAtTimeOfRequest.toString(),
    'conclusion': conclusion.index,
  };
}

class ForceUpdateStorage() {
  final Future<SharedPreferences> _getPrefs = SharedPreferences.getInstance();

  static const _mostRecentResultKey = 'most_recent_result';

  Future<ForceUpdateResult?> readMostRecentResult() async {
    final prefs = await _getPrefs;

    final mostRecentResult = prefs.getString(_mostRecentResultKey);
    if (mostRecentResult == null) {
      return null;
    }

    return ForceUpdateResult.fromJson(
      jsonDecode(mostRecentResult) as Map<String, dynamic>,
    );
  }

  Future<void> writeResult(ForceUpdateResult result) async {
    final prefs = await _getPrefs;
    await prefs.setString(_mostRecentResultKey, jsonEncode(result.toJson()));
  }
}
