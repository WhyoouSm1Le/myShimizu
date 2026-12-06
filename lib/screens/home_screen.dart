import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/core/formatters.dart';
import 'package:myshimizu/core/theme.dart';
import 'package:myshimizu/core/time_format.dart';
import 'package:myshimizu/domain/device_logic.dart';
import 'package:myshimizu/models/device_status.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/providers/auth_provider.dart';
import 'package:myshimizu/providers/controllers.dart';
import 'package:myshimizu/providers/device_providers.dart';
import 'package:myshimizu/providers/membership_providers.dart';
import 'package:myshimizu/repositories/failures.dart';
import 'package:myshimizu/screens/duration_dialog.dart';
import 'package:myshimizu/widgets/app_header.dart';
import 'package:myshimizu/widgets/app_icon.dart';
import 'package:myshimizu/widgets/cards.dart';
import 'package:myshimizu/widgets/common.dart';
import 'package:myshimizu/widgets/pump_visual.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ValueNotifier<int> _selected = ValueNotifier<int>(10);

  @override
  void dispose() {
    _selected.dispose();
    super.dispose();
  }

  Future<void> _handlePower(PumpView view) async {
    final pump = ref.read(pumpControllerProvider.notifier);

    if (view.mine != null) {
      await pump.withdraw();
      return;
    }
    if (!view.online) return;
    final minutes = await showDurationDialog(context, selected: _selected);
    if (!mounted) return;
    if (minutes != null) await pump.requestRun(minutes);
  }

  Future<void> _confirmEmergencyStop() async {
    final ok = await showDialog<bool>(
      context: context, 
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFF4F8F5),
        title: Text('Emergency stop?', style: sora(18, color: const Color(0xFF173235))),
        content: Text(
          'This cancels the pump requests of ALL users. The pump will switch off.',
          style: manrope(11, color: const Color(0xFF516965), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false), 
            child: Text(
              'CANCEL',
              style: manrope(9, w: FontWeight.w800, color: const Color(0xFF516965), em: .1),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true), 
            child: Text(
              'STOP ALL',
              style: manrope(9, w: FontWeight.w800, color: const Color(0xFFB25F43), em: .1),
            )
          ),
        ],
      ) 
    );
    if (ok == true && mounted) {
      await ref.read(pumpControllerProvider.notifier).stopAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(pumpControllerProvider, (previous, next) {
      if (!next.hasError) return;
      final e = next.error;
      final message = e is RepositoryFailure ? e.message : 'Something went wrong. Please try again.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(message, style: manrope(11, color: Colors.white)),
          backgroundColor: const Color(0xFF3B1F1A),
          behavior: SnackBarBehavior.floating,
        ));
    });

    final view = ref.watch(pumpViewProvider);
    final user = ref.watch(authProvider);
    final role = ref.watch(roleProvider);
    final status = dataOf(ref.watch(deviceStatusProvider));
    final agoSeconds = ref.watch(lastSeenAgoSecondsProvider);
    final requestedToday = ref.watch(requestedTodayMinutesProvider);
    final names = dataOf(ref.watch(memberNamesProvider)) ?? const <String, String>{};

    final screen = screenOf(MediaQuery.sizeOf(context).width);
    final mobile = screen == Screen.mobile;
    final firstName = (user?.name ?? '').split(' ').first;

    final control = _ControlCard(
      view: view,
      requestedToday: requestedToday, 
      mobile: mobile, 
      onPower: () => _handlePower(view),
    );

    final connection = _connectionCard(view.link, status, agoSeconds, mobile);
    final pumpCard = _pumpCard(view, status, names, user?.uid, mobile);

    final showEmergency = role.isOwner && (view.running || view.active.isNotEmpty);
    final emergency = showEmergency
        ? Padding(
            padding: const EdgeInsets.only(top: 14),
            child: _EmergencyStopBar(onTap: _confirmEmergencyStop),
          )
        : const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppHeader(
          eyebrow: headerDate(DateTime.now()), 
          title: 'Hello, $firstName',
        ),
        if (view.link == DeviceLink.offline)
          const Padding(padding: EdgeInsets.only(bottom: 14), child: _OfflineBanner()),
        if (mobile) ...[
          SizedBox(
            height: 331 + 286,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 405,
                  child: PumpVisual(mobile: true),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  top: 331,
                  height: 286,
                  child: control,
                )
              ],
            ),
          ),
          const SizedBox(height: 11),
          connection,
          const SizedBox(height: 10),
          pumpCard,
          emergency,
        ] else ...[
          LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth;
            final cardW = screen == Screen.tablet ? w * .42 : math.min(w * .37, 390.0);

            return SizedBox(
              height: 540 + 104 - 39,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: 540,
                    child: PumpVisual(mobile: false),
                  ),
                  Positioned(
                    top: 28,
                    right: 28,
                    width: cardW,
                    height: 484,
                    child: control,
                  ),
                  Positioned(
                    left: 18,
                    right: 18,
                    top: 540 - 39,
                    child: Row(
                      children: [
                        Expanded(child: connection),
                        const SizedBox(width: 14),
                        Expanded(child: pumpCard),
                      ],
                    )
                  )
                ],
              ),
            );
          }),
          emergency,
        ]
      ],
    );
  }

  Widget _connectionCard(DeviceLink link, DeviceStatus? status, int? ago, bool mobile) {
    final h = mobile ? 92.0 : 104.0;
    switch (link) {
      case DeviceLink.connected:
        return StatusCard(
          icon: 'wifi',
          tone: StatusTone.green,  
          kicker: 'ESP32 CONNECTION', 
          title: 'Connected to cloud', 
          body: ago == null ? 'Receiving data' : 'Data synced ${formatAgo(ago)}',
          trailing: SignalBars(level: status?.signalLevel ?? 0),
          compact: mobile,
          minHeight: h,
        );
      case DeviceLink.offline:
        return StatusCard(
          icon: 'wifi',
          tone: StatusTone.red, 
          kicker: 'ESP32 CONNECTION', 
          title: 'ESP32 disconnected', 
          body: ago == null ? 'No signal from the device yet' : 'Last seen ${formatAgo(ago)}',
          trailing: const MiniBadge('OFFLINE', tone: StatusTone.red),
          compact: mobile,
          minHeight: h,
        );
      case DeviceLink.checking:
        return StatusCard(
          icon: 'wifi',
          tone: StatusTone.amber,
          kicker: 'ESP32 CONNECTION', 
          title: 'Checking connection…', 
          body: 'Waiting for the cloud',
          compact: mobile,
          minHeight: h,
        );
    }
  }

  Widget _pumpCard(PumpView view, DeviceStatus? status, Map<String, String> names,
      String? myUid, bool mobile) {
    final h = mobile ? 92.0 : 104.0;

    if (!view.online) {
      return StatusCard(
        icon: 'droplet',
        tone: StatusTone.amber,
        kicker: 'PUMP STATUS',
        title: 'Pump status unknown',
        body: view.link == DeviceLink.offline
            ? 'The ESP32 is offline'
            : 'Waiting for the connection',
        compact: mobile,
        minHeight: h,
      );
    }

    final who = view.active
        .map((r) => r.uid == myUid ? 'You' : (names[r.uid] ?? 'Member'))
        .join(', ');

    String title;
    String body;
    if (view.running) {
      title = 'Water pump is running';
      body = '$who · until ${view.endsAt == null ? '--:--' : formatClock(view.endsAt!)}';
    } else if (view.starting) {
      title = 'Pump is starting';
      body = 'Waiting for the ESP32 to respond';
    } else if (view.failsafe == 'cloud_loss') {
      title = 'Water pump is idle';
      body = 'Stopped by failsafe: connection was lost';
    } else if (view.failsafe == 'max_runtime') {
      title = 'Water pump is idle';
      body = 'Stopped by failsafe: maximum run time reached';
    } else {
      title = 'Water pump is idle';
      body = 'Waiting for a request';
    }

    return StatusCard(
      icon: 'droplet',
      tone: StatusTone.amber,
      kicker: 'PUMP STATUS',
      title: title,
      body: body,
      trailing: MiniBadge(
        view.running ? 'ON' : 'IDLE',
        tone: view.running ? StatusTone.green : StatusTone.amber,
      ),
      compact: mobile,
      minHeight: h,
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Glass(
      blur: 12,
      radius: BorderRadius.circular(14),
      color: rgba(250, 232, 226, .9),
      border: Border.all(color: rgba(178, 95, 67, .25)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          const AppIcon('wifi', size: 20, color: Color(0xFFB25F43)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('ESP32 DISCONNECTED',
                    style: manrope(
                        9, 
                        w: FontWeight.w800, 
                        color: const Color(0xFF8A432C), 
                        em: .12
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'The pump can’t be started until the device is back online. '
                  'You can still cancel your own request.',
                  style: manrope(
                      9,
                      color: const Color(0xFF8A5A4A),
                      height: 1.45,
                    ),
                )
              ],
            )
          )
        ],
      ),
    );
  }
}

class _EmergencyStopBar extends StatelessWidget {
  final VoidCallback onTap;

  const _EmergencyStopBar({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tappable(
      onTap: onTap,
      semanticLabel: 'Emergency stop',
      builder: (context, hovering) => Lift(
        hover: hovering, 
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: rgba(178, 95, 67, hovering ? .16 : .1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: rgba(178, 95, 67, .35)),
          ),
          child: Row(
            children: [
              const AppIcon('power', size: 18, color: Color(0xFFB25F43)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'EMERGENCY STOP · CANCEL ALL USERS’ REQUESTS',
                  style: manrope(
                    9,
                    w: FontWeight.w800,
                    color: const Color(0xFF8A432C),
                    em: .1,
                  ),
                )
              )
            ],
          ),
        )
      ),
    );
  }
}

class _ControlCard extends StatelessWidget {
  final PumpView view;
  final int requestedToday;
  final bool mobile;
  final VoidCallback onPower;
  
  const _ControlCard({
    required this.view,
    required this.requestedToday,
    required this.mobile,
    required this.onPower,
  });

  @override
  Widget build(BuildContext context) {
    final pad = mobile ? 21.0 : 27.0;
    final divider = rgba(171, 219, 211, .12);

    final offline = view.link == DeviceLink.offline;
    final checking = view.link == DeviceLink.checking;
    final hasMine = view.mine != null;
    final disabled = !hasMine && !view.online;

    final title = offline
        ? 'ESP32 is offline'
        : checking
            ? 'Checking device…'
            : view.running
                ? 'Pump is running'
                : view.starting
                    ? 'Pump is starting'
                    : 'Pump is stopped';

    final indicatorColor = offline
        ? const Color(0xFFD9775B)
        : checking
            ? const Color(0xFFD49750)
            : const Color(0xFF52C78C);
    final indicatorLabel =
        offline ? 'OFFLINE' : checking ? 'CHECKING' : view.running ? 'ACTIVE' : 'STANDBY';

    final buttonTitle = hasMine ? (view.online ? 'TURN OFF' : 'CANCEL REQUEST') : 'TURN ON';
    final buttonSub = disabled
        ? (offline ? 'ESP32 DISCONNECTED' : 'CHECKING CONNECTION…')
        : hasMine
            ? (view.starting
                ? 'WAITING FOR DEVICE…'
                : '${formatCountdown(view.myRemainingSeconds)} REMAINING')
            : 'SELECT RUN DURATION';

    final heading = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Kicker('MAIN CONTROL', color: Color(0xFF6F9691)),
              const SizedBox(height: 8),
              Text(
                title,
                style: sora(
                  21, color: const Color(0xFFF4FFFC), em: -.035,
                ),
              ),
            ],
          )
        ),
        const SizedBox(width: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StatusDot(color: indicatorColor),
            const SizedBox(width: 8),
            Text(
              indicatorLabel,
              style: manrope(
                8, w: FontWeight.w800, color: const Color(0xFF9AB7B2), em: .1,
              ),
            ),
          ],
        )
      ],
    );

    final button = Tappable(
      onTap: disabled ? null : onPower,
      semanticLabel: buttonTitle,
      builder: (context, hover) => Lift(
        hover: hover && !disabled, 
        child: Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: disabled
                ? lg(135, const [Color(0xFF2B4141), Color(0xFF223636)])
                : lg(135, const [Color(0xFF71E7D7), Color(0xFFA8F2E8)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: disabled ? rgba(120, 160, 155, .18) : rgba(111, 235, 217, .16)),
            boxShadow: disabled
                ? null
                : [
                  BoxShadow(
                    color: rgba(68, 221, 201, hover ? .23 : .14),
                    offset: Offset(0, hover ? 17 : 13),
                    blurRadius: hover ? 40 : 34,
                  ),
                ],
          ),
          child: Row(
            children: [
              PowerIcon(
                size: 47, 
                bg: disabled ? const Color(0xFF17292A) : const Color(0xFF0B3335), 
                fg: disabled ? const Color(0xFF5E7B78) : const Color(0xFF79E1D4), 
                iconSize: 28,
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      buttonTitle,
                      style: manrope(
                        12,
                        w: FontWeight.w700,
                        color: disabled ? const Color(0xFF8FA9A6) : const Color(0xFF062B2B),
                        em: .1
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      buttonSub,
                      style: manrope(
                        7,
                        w: FontWeight.w800,
                        color: disabled ? const Color(0xFF6F8A87) : const Color(0xFF3B746F),
                        em: .11
                      ),
                    ),
                  ],
                )
              ),
              const SizedBox(width: 15),
              AppIcon(
                'arrow',
                size: 20,
                color: disabled ? const Color(0xFF5E7B78) : const Color(0xFF062B2B),
              )
            ],
          )
        )
      )
    );

    Widget meta(String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: manrope(
          7, w: FontWeight.w800, color: const Color(0xFF62837F), em: .13,
        ),
      ),
      const SizedBox(height: 7),
      Text(
        value,
        style: manrope(
          10, w: FontWeight.w700, color: const Color(0xFFDCEAE7), em: .06,
        ),
      )
    ],
  );

    final metaRow = Container(
    padding: const EdgeInsets.only(top: 19),
    decoration: BoxDecoration(border: Border(top: BorderSide(color: divider))),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: view.running
                ? meta('TIME REMAINING', formatCountdown(view.remainingSeconds))
                : meta('MODE', 'ON REQUEST'),
          ),
          Expanded(
            child: Container(
              padding: const EdgeInsets.only(left: 21),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: divider)),
              ),
              child: meta(
                'REQUESTED TODAY', 
                formatMinutes(requestedToday),
              ),
            ),
          )
        ],
      ),
    ),
  );
  
    return Glass(
      blur: 20,
      radius: BorderRadius.circular(mobile ? 20 : 22),
      gradient: view.running
          ? lg(145, [rgba(5, 28, 30, .94), rgba(14, 50, 48, .9)])
          : lg(145, [rgba(5, 26, 29, .94), rgba(12, 42, 43, .89)]),
      border: Border.all(color: rgba(167, 226, 217, .16)),
      shadows: [
        BoxShadow(
          color: rgba(3, 22, 24, .3), 
          offset: const Offset(0, 26), 
          blurRadius: 60,
        ),
      ],
      padding: EdgeInsets.all(pad),
      child: DefaultTextStyle(
        style: manrope(12, color: const Color(0xFFE9F7F4)), 
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading,
            if (mobile) ...[
              const SizedBox(height: 27),
              button,
              const SizedBox(height: 27)
            ] else
              Expanded(child: Center(child: button)),
            metaRow,
          ],
        )
      ),
    );
  }
}