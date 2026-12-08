import 'dart:math';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:async';

/// ---------------------------------------------------------------------------
/// DEMO STATE (mock data)
///
/// There is no backend yet. This one object plays the role of the cloud so the
/// parent screens and the child screens can talk to each other inside a single
/// running app. When Firebase is connected, each field below becomes a
/// Firestore document or stream (see the README for the mapping) and the
/// screens only need to swap `demo.xyz` for a stream or repository call.
/// ---------------------------------------------------------------------------

enum ShareStatus { idle, waiting, active, declined, ended }

enum PairResult { ok, wrong, expired }

class AppLimit {
  AppLimit({
    required this.category,
    required this.icon,
    required this.dailyLimitMin,
    required this.usedMin,
  });

  final String category;
  final IconData icon;
  int dailyLimitMin;
  final int usedMin;

  double get fraction => dailyLimitMin == 0
      ? 0.0
      : (usedMin / dailyLimitMin).clamp(0.0, 1.0).toDouble();

  bool get reached => usedMin >= dailyLimitMin;

  bool get nearly => !reached && usedMin >= dailyLimitMin * 0.8;
}

class ConsentEntry {
  const ConsentEntry(this.time, this.text);

  final DateTime time;
  final String text;
}

class LocationData {
  const LocationData({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.speedKmh,
    required this.direction,
    required this.updatedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final double speedKmh;
  final double direction;
  final DateTime updatedAt;

  bool get isMoving => speedKmh > 1.5;
}

class DemoState extends ChangeNotifier {
  DemoState() {
    // Pretend the parent already created an invitation so the child
    // "first-time setup" demo works straight away.
    createPairingCode();
    consentLog.clear();
    _log('Family group created');
  }

  final String childName = 'Amani';
  String parentEmail = 'parent@example.com';

  // ---- Pairing -------------------------------------------------------------
  bool childPaired = true;
  String? pairingCode; // null once used
  DateTime? pairingExpiresAt;

  bool get codeValid =>
      pairingCode != null &&
      pairingExpiresAt != null &&
      DateTime.now().isBefore(pairingExpiresAt!);

  String get formattedCode {
    final c = pairingCode;
    if (c == null || c.length != 6) return '';
    return '${c.substring(0, 3)} ${c.substring(3)}';
  }

  /// Short-lived (10 minutes), single-use code - as described in the proposal.
  String createPairingCode() {
    final code = (100000 + Random().nextInt(900000)).toString();
    pairingCode = code;
    pairingExpiresAt = DateTime.now().add(const Duration(minutes: 10));
    notifyListeners();
    return code;
  }

  PairResult tryPair(String input) {
    final digits = input.replaceAll(RegExp(r'\D'), '');
    if (pairingCode == null) return PairResult.wrong;
    if (!codeValid) return PairResult.expired;
    if (digits != pairingCode) return PairResult.wrong;

    pairingCode = null;
    pairingExpiresAt = null;
    childPaired = true;
    _log("$childName's phone paired with a single-use code");
    notifyListeners();
    return PairResult.ok;
  }

  // ---- Limits and bedtime --------------------------------------------------
  final List<AppLimit> limits = [
    AppLimit(
      category: 'Social apps',
      icon: Icons.forum_outlined,
      dailyLimitMin: 60,
      usedMin: 25,
    ),
    AppLimit(
      category: 'Games',
      icon: Icons.sports_esports_outlined,
      dailyLimitMin: 45,
      usedMin: 40,
    ),
    AppLimit(
      category: 'Video',
      icon: Icons.play_circle_outline,
      dailyLimitMin: 60,
      usedMin: 35,
    ),
    AppLimit(
      category: 'Learning',
      icon: Icons.menu_book_outlined,
      dailyLimitMin: 120,
      usedMin: 20,
    ),
    AppLimit(
      category: 'Other apps',
      icon: Icons.apps_outlined,
      dailyLimitMin: 60,
      usedMin: 15,
    ),
  ];

  int get totalUsedMin => limits.fold(0, (sum, l) => sum + l.usedMin);

  /// Previous six days (mock) followed by today's real total.
  List<int> get weeklyMinutes => [150, 170, 120, 140, 160, 210, totalUsedMin];

  bool bedtimeOn = true;
  TimeOfDay bedtimeStart = const TimeOfDay(hour: 21, minute: 0);
  TimeOfDay wakeTime = const TimeOfDay(hour: 6, minute: 30);

  void setLimit(AppLimit limit, int minutes) {
    limit.dailyLimitMin = minutes;
    notifyListeners();
  }

  void setBedtimeOn(bool value) {
    bedtimeOn = value;
    notifyListeners();
  }

  void setBedtimeStart(TimeOfDay t) {
    bedtimeStart = t;
    notifyListeners();
  }

  void setWakeTime(TimeOfDay t) {
    wakeTime = t;
    notifyListeners();
  }

  // ---- Location (always the child's choice) --------------------------------

  bool locationShared = true;
  int locationAgeMin = 5;

  LocationData? currentLocation;
  String locationError = '';
  bool isTrackingLocation = false;
  StreamSubscription<Position>? _locationSubscription;

  double? _previousLatitude;
  double? _previousLongitude;

  void setLocationShared(bool value) {
    locationShared = value;

    if (!value) {
      unawaited(_locationSubscription?.cancel());
      _locationSubscription = null;
      currentLocation = null;
      isTrackingLocation = false;
      locationError = '';
      _previousLatitude = null;
      _previousLongitude = null;
    }

    _log(value
        ? '$childName turned location sharing on'
        : '$childName turned location sharing off');

    notifyListeners();
  }

  Future<void> startLocationTracking() async {
    if (!locationShared) return;

    try {
      locationError = '';

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        locationError = 'Please enable location services.';
        notifyListeners();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        locationError = 'Location permission was not granted.';
        notifyListeners();
        return;
      }

      isTrackingLocation = true;
      notifyListeners();

      const settings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      );

      await _locationSubscription?.cancel();

      _locationSubscription = Geolocator.getPositionStream(
        locationSettings: settings,
      ).listen(
        (Position position) {
          if (!locationShared) return;

          final previousLat = _previousLatitude;
          final previousLon = _previousLongitude;

          double direction = 0;

          if (previousLat != null && previousLon != null) {
            direction = Geolocator.bearingBetween(
              previousLat,
              previousLon,
              position.latitude,
              position.longitude,
            );
          }

          final speedKmh = position.speed < 0.5 ? 0.0 : position.speed * 3.6;

          currentLocation = LocationData(
            latitude: position.latitude,
            longitude: position.longitude,
            accuracy: position.accuracy,
            speedKmh: speedKmh,
            direction: direction,
            updatedAt: DateTime.now(),
          );

          _previousLatitude = position.latitude;
          _previousLongitude = position.longitude;

          notifyListeners();
        },
        onError: (error) {
          locationError = 'Unable to receive GPS updates.';
          isTrackingLocation = false;
          notifyListeners();
        },
      );
    } catch (e) {
      locationError = 'Could not start location tracking.';
      isTrackingLocation = false;
      notifyListeners();
    }
  }

  // ---- Screen sharing (consent flow) ---------------------------------------
  ShareStatus shareStatus = ShareStatus.idle;
  DateTime? shareStartedAt;
  Duration? lastShareDuration;

  void requestShare() {
    if (shareStatus == ShareStatus.waiting ||
        shareStatus == ShareStatus.active) {
      return;
    }
    shareStatus = ShareStatus.waiting;
    _log('Parent requested a screen-share session');
    notifyListeners();
  }

  void cancelRequest() {
    if (shareStatus != ShareStatus.waiting) return;
    shareStatus = ShareStatus.idle;
    _log('Parent cancelled the request');
    notifyListeners();
  }

  void approveShare() {
    if (shareStatus != ShareStatus.waiting) return;
    shareStatus = ShareStatus.active;
    shareStartedAt = DateTime.now();
    _log('$childName approved screen sharing');
    notifyListeners();
  }

  void declineShare() {
    if (shareStatus != ShareStatus.waiting) return;
    shareStatus = ShareStatus.declined;
    _log('$childName declined screen sharing');
    notifyListeners();
  }

  void stopShare({required bool byChild}) {
    if (shareStatus != ShareStatus.active) return;
    final started = shareStartedAt;
    lastShareDuration =
        started == null ? Duration.zero : DateTime.now().difference(started);
    shareStatus = ShareStatus.ended;
    _log(byChild ? '$childName ended the session' : 'Parent ended the session');
    notifyListeners();
  }

  void resetShare() {
    shareStatus = ShareStatus.idle;
    notifyListeners();
  }

  // ---- Consent history (audit trail) ---------------------------------------
  final List<ConsentEntry> consentLog = [];

  void _log(String text) {
    consentLog.insert(0, ConsentEntry(DateTime.now(), text));
  }
}

/// The single shared instance used by the whole prototype.
final DemoState demo = DemoState();
