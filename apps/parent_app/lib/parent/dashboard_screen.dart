import 'package:flutter/material.dart';

import '../state/demo_state.dart';

import 'package:shared_ui/theme/app_theme.dart';

import 'package:shared_ui/widgets/common.dart';

import 'invite_child_screen.dart';
import 'screen_share_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenLimits});

  final VoidCallback onOpenLimits;

  void _comingSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name is planned for a later release.')),
    );
  }

  void _openShare(BuildContext context) {
    if (demo.shareStatus == ShareStatus.declined ||
        demo.shareStatus == ShareStatus.ended) {
      demo.resetShare();
    }

    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ScreenShareScreen()));
  }

  List<String> _weekLabels() {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();

    return List.generate(7, (i) {
      if (i == 6) return 'Today';
      final d = now.subtract(Duration(days: 6 - i));
      return names[d.weekday - 1];
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: demo,
      builder: (context, _) {
        final week = demo.weeklyMinutes;
        final average = week.isEmpty
            ? 0
            : week.reduce((a, b) => a + b) ~/ week.length;

        final totalLimit = demo.limits.fold<int>(
          0,
          (sum, item) => sum + item.dailyLimitMin,
        );

        final progress = totalLimit == 0
            ? 0.0
            : (demo.totalUsedMin / totalLimit).clamp(0.0, 1.0);

        final locationStale = demo.locationAgeMin > 30;

        return PageBody(
          children: [
            // HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PARENTGUARD',
                        style: TextStyle(
                          color: AppColors.tealDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Good afternoon!',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Here's your family's digital wellbeing overview.",
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 46,
                  width: 46,
                  decoration: BoxDecoration(
                    color: AppColors.blueTint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.blueDark,
                    size: 25,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 22),

            // CHILD PROFILE HERO
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF123C61),
                    Color(0xFF176D83),
                    Color(0xFF159C91),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.teal.withValues(alpha: 0.18),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 52,
                        width: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.17),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: const Icon(
                          Icons.smartphone_rounded,
                          color: Colors.white,
                          size: 29,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "${demo.childName}'s device",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              demo.childPaired
                                  ? 'Device connected'
                                  : 'No device connected',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        demo.childPaired
                            ? Icons.verified_rounded
                            : Icons.warning_amber_rounded,
                        color: demo.childPaired
                            ? const Color(0xFF9BF2CF)
                            : Colors.orangeAccent,
                        size: 26,
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.shield_rounded,
                          color: Color(0xFF9BF2CF),
                          size: 17,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          demo.childPaired
                              ? 'Supervision is active'
                              : 'Waiting for device pairing',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (demo.shareStatus == ShareStatus.active) ...[
                    const SizedBox(height: 14),
                    LiveShareBanner(
                      message: 'Screen sharing is live',
                      actionLabel: 'View',
                      onAction: () => _openShare(context),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 25),

            // LIVE CHILD LOCATION
            const SectionLabel('Live child location'),

            _LiveLocationCard(
              location: demo.currentLocation,
              sharingEnabled: demo.locationShared,
              isTracking: demo.isTrackingLocation,
              error: demo.locationError,
            ),

            const SizedBox(height: 25),

            // WEEKLY ACTIVITY
            Row(
              children: [
                Expanded(
                  child: _OverviewCard(
                    title: 'Screen time',
                    value: fmtMinutes(demo.totalUsedMin),
                    subtitle: 'Used today',
                    icon: Icons.hourglass_bottom_rounded,
                    color: AppColors.blue,
                    child: SizedBox(
                      height: 65,
                      width: 65,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            height: 58,
                            width: 58,
                            child: CircularProgressIndicator(
                              value: progress,
                              strokeWidth: 7,
                              backgroundColor: AppColors.blueTint,
                              valueColor: const AlwaysStoppedAnimation(
                                AppColors.blue,
                              ),
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          const Icon(
                            Icons.timelapse_rounded,
                            color: AppColors.blueDark,
                            size: 25,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _OverviewCard(
                    title: 'Location',
                    value: demo.locationShared ? 'Shared' : 'Off',
                    subtitle: demo.locationShared
                        ? (locationStale
                              ? 'Last updated ${demo.locationAgeMin} min ago'
                              : 'Updated ${demo.locationAgeMin} min ago')
                        : 'Sharing disabled by child',
                    icon: Icons.location_on_rounded,
                    color: AppColors.tealDark,
                    child: Container(
                      height: 57,
                      width: 57,
                      decoration: BoxDecoration(
                        color: AppColors.tealTint,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        demo.locationShared
                            ? Icons.location_on_rounded
                            : Icons.location_off_rounded,
                        color: AppColors.tealDark,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // WEEKLY ACTIVITY
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SectionLabel('Weekly activity'),
                Text(
                  '7 days',
                  style: TextStyle(
                    color: AppColors.tealDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),

            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Daily average',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    fmtMinutes(average),
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _WeeklyChart(minutes: week, labels: _weekLabels()),
                ],
              ),
            ),

            const SizedBox(height: 25),

            // QUICK CONTROLS
            const SectionLabel('Quick controls'),

            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    title: 'App limits',
                    subtitle: 'Manage usage',
                    icon: Icons.timer_rounded,
                    color: const Color(0xFFE4F0FF),
                    iconColor: AppColors.blueDark,
                    onTap: onOpenLimits,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionCard(
                    title: 'Bedtime',
                    subtitle: demo.bedtimeOn ? 'Schedule active' : 'Turn on',
                    icon: Icons.nightlight_round,
                    color: const Color(0xFFECE9FF),
                    iconColor: const Color(0xFF6556B5),
                    onTap: onOpenLimits,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: _ActionCard(
                    title: 'Website safety',
                    subtitle: 'Coming soon',
                    icon: Icons.shield_rounded,
                    color: const Color(0xFFE1F5EE),
                    iconColor: AppColors.tealDark,
                    onTap: () => _comingSoon(context, 'Website safety'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionCard(
                    title: 'Usage reports',
                    subtitle: 'Coming soon',
                    icon: Icons.analytics_rounded,
                    color: const Color(0xFFFFF1DC),
                    iconColor: AppColors.amber,
                    onTap: () => _comingSoon(context, 'Usage reports'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // SCREEN SHARE
            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: AppColors.blueDark,
                borderRadius: BorderRadius.circular(23),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.screen_share_rounded,
                    color: Colors.white,
                    size: 29,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Screen sharing',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Request to view your child’s screen. '
                    'Your child must approve the request.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 17),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _openShare(context),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(switch (demo.shareStatus) {
                        ShareStatus.active => 'View active session',
                        ShareStatus.waiting => 'View pending request',
                        _ => 'Request screen sharing',
                      }),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.blueDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // INVITE CHILD
            SecondaryButton(
              icon: Icons.person_add_alt_1_rounded,
              label: "Invite ${demo.childName}'s device",
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const InviteChildScreen(),
                ),
              ),
            ),

            const SizedBox(height: 15),
          ],
        );
      },
    );
  }
}

// ------------------------------------------------------------
// OVERVIEW CARD
// ------------------------------------------------------------

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.child,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 13),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          Align(alignment: Alignment.center, child: child),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// QUICK ACTION CARD
// ------------------------------------------------------------

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 43,
                width: 43,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 23),
              ),
              const SizedBox(height: 13),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// WEEKLY CHART
// ------------------------------------------------------------

class _WeeklyChart extends StatelessWidget {
  const _WeeklyChart({required this.minutes, required this.labels});

  final List<int> minutes;
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    if (minutes.isEmpty) {
      return const Text('No usage data available yet.');
    }

    final maxValue = minutes.reduce((a, b) => a > b ? a : b);

    final safeMax = maxValue <= 0 ? 1 : maxValue;
    final last = minutes.length - 1;

    return Semantics(
      label: 'Weekly screen time chart',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < minutes.length; i++)
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: 115,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        width: 20,
                        height: minutes[i] <= 0
                            ? 3
                            : 100 * minutes[i] / safeMax,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: i == last
                                ? [AppColors.teal, AppColors.tealDark]
                                : [AppColors.blueBar, AppColors.blue],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    i < labels.length ? labels[i] : '',
                    style: TextStyle(
                      fontSize: 10,
                      color: i == last ? AppColors.tealDark : AppColors.muted,
                      fontWeight: i == last ? FontWeight.w900 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LiveLocationCard extends StatelessWidget {
  const _LiveLocationCard({
    required this.location,
    required this.sharingEnabled,
    required this.isTracking,
    required this.error,
  });

  final LocationData? location;
  final bool sharingEnabled;
  final bool isTracking;
  final String error;

  String _direction(double degrees) {
    const directions = [
      'North',
      'North-East',
      'East',
      'South-East',
      'South',
      'South-West',
      'West',
      'North-West',
    ];

    final index = ((degrees % 360) / 45).round() % 8;
    return directions[index];
  }

  String _updatedTime(DateTime date) {
    final time = date.toLocal();
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  Widget _detail(String label, String value, IconData icon) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.tealDark, size: 20),
          const SizedBox(height: 7),
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasLocation = location != null;

    String status;
    Color statusColor;

    if (!sharingEnabled) {
      status = 'Location sharing is off';
      statusColor = AppColors.muted;
    } else if (error.isNotEmpty) {
      status = error;
      statusColor = Colors.red;
    } else if (hasLocation && location!.isMoving) {
      status = 'Child is moving';
      statusColor = AppColors.tealDark;
    } else if (hasLocation) {
      status = 'Child is stationary';
      statusColor = AppColors.tealDark;
    } else if (isTracking) {
      status = 'Waiting for GPS signal...';
      statusColor = AppColors.amber;
    } else {
      status = 'Location not available yet';
      statusColor = AppColors.muted;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 45,
                width: 45,
                decoration: BoxDecoration(
                  color: AppColors.tealTint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.location_on_rounded,
                  color: AppColors.tealDark,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'GPS tracking',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                hasLocation
                    ? Icons.gps_fixed_rounded
                    : Icons.gps_not_fixed_rounded,
                color: statusColor,
                size: 23,
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (hasLocation) ...[
            const Text(
              'CURRENT COORDINATES',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Lat: ${location!.latitude.toStringAsFixed(6)}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Long: ${location!.longitude.toStringAsFixed(6)}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const Divider(height: 28),
            Row(
              children: [
                _detail(
                  'Speed',
                  '${location!.speedKmh.toStringAsFixed(1)} km/h',
                  Icons.speed_rounded,
                ),
                _detail(
                  'Direction',
                  location!.isMoving
                      ? _direction(location!.direction)
                      : 'Stationary',
                  Icons.explore_rounded,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                _detail(
                  'GPS accuracy',
                  '±${location!.accuracy.toStringAsFixed(0)} m',
                  Icons.gps_fixed_rounded,
                ),
                _detail(
                  'Last updated',
                  _updatedTime(location!.updatedAt),
                  Icons.access_time_rounded,
                ),
              ],
            ),
          ] else ...[
            const Text(
              'GPS coordinates and movement details will appear here '
              'when a location update is received.',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
