
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../api/api_client.dart';
import '../../api/api_settings.dart';
import '../../preferences/user_getstorage.dart';
import '../../utils/app_colors.dart';
import '../../utils/route_observer.dart';
import '../../widget/states.dart';
import '../auth/login_screen.dart';

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key, this.active = false});

  final bool active;

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with RouteAware {
  bool loading = true;
  bool ticketLoading = false;
  bool takingNumber = false;
  bool cancellingTicket = false;

  String boardError = '';
  String ticketError = '';

  Map<String, dynamic> queue = {};
  Map<String, dynamic> placeInfo = {};
  Map<String, dynamic>? ticket;

  bool? _queueEnabled;
  bool? _placeOpenNow;

  bool _placeInfoLoaded = false;
  bool _placeInfoLoading = false;

  String placeInfoError = '';

  Timer? _poller;
  bool _requestRunning = false;
  Future<bool>? _ticketRefreshFuture;
  int _ticketMutationVersion = 0;

  PageRoute<dynamic>? _subscribedRoute;
  bool _routeCurrent = true;

  bool get _shouldPoll => widget.active && _routeCurrent;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final route = ModalRoute.of(context);

    if (route is PageRoute<dynamic> && route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        doriRouteObserver.unsubscribe(this);
      }

      _subscribedRoute = route;
      _routeCurrent = route.isCurrent;

      doriRouteObserver.subscribe(this, route);

      if (_shouldPoll) {
        load();
        _startPolling();
      } else {
        _stopPolling();
      }
    }
  }

  @override
  void didUpdateWidget(covariant LiveScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_shouldPoll && !oldWidget.active) {
      load();
      _startPolling();
    } else if (!_shouldPoll) {
      _stopPolling();
    }
  }

  @override
  void didPush() {
    _routeCurrent = true;

    if (_shouldPoll) {
      load();
      _startPolling();
    }
  }

  @override
  void didPushNext() {
    _routeCurrent = false;
    _stopPolling();
  }

  @override
  void didPopNext() {
    _routeCurrent = true;

    if (_shouldPoll) {
      load();
      _startPolling();
    }
  }

  @override
  void didPop() {
    _routeCurrent = false;
    _stopPolling();
  }

  void _startPolling() {
    _stopPolling();

    _poller = Timer.periodic(
      const Duration(seconds: 20),
          (_) {
        if (mounted && _shouldPoll) {
          load(silent: true);
        }
      },
    );
  }

  void _stopPolling() {
    _poller?.cancel();
    _poller = null;
  }

  @override
  void dispose() {
    doriRouteObserver.unsubscribe(this);
    _stopPolling();
    super.dispose();
  }

  /// Removes known API response envelopes without unwrapping
  /// arbitrary business data.
  dynamic _unwrapEnvelope(dynamic value) {
    var current = value;

    for (var i = 0; i < 4; i++) {
      if (current is Map && current.containsKey('data')) {
        final keys = current.keys.map((key) => '$key').toSet();

        const envelopeKeys = {
          'data',
          'meta',
          'message',
          'success',
        };

        if (keys.every(envelopeKeys.contains)) {
          current = current['data'];
          continue;
        }
      }

      break;
    }

    return current;
  }

  Map<String, dynamic>? _mapPayload(dynamic value) {
    final unwrapped = _unwrapEnvelope(value);

    if (unwrapped is! Map) return null;

    final map = Map<String, dynamic>.from(unwrapped);

    for (final key in [
      'ticket',
      'my_ticket',
      'queue_ticket',
      'current_ticket',
    ]) {
      final nested = map[key];

      if (nested is Map) {
        return Map<String, dynamic>.from(nested);
      }
    }

    return map;
  }

  Map<String, dynamic>? _boardPayload(dynamic value) {
    final unwrapped = _unwrapEnvelope(value);

    if (unwrapped is! Map) return null;

    var board = Map<String, dynamic>.from(unwrapped);

    // Support the documented board wrappers while preserving
    // explicit fields at the top level.
    for (final key in [
      'queue',
      'board',
      'queue_state',
      'stats',
      'summary',
    ]) {
      final nested = board[key];

      if (nested is Map) {
        board = Map<String, dynamic>.from(nested)
          ..addAll(board);
      }
    }

    return board;
  }

  Future<void> _loadPlaceInfo({bool force = false}) async {
    if (_placeInfoLoading ||
        (_placeInfoLoaded && !force)) {
      return;
    }

    _placeInfoLoading = true;

    try {
      final result = await ApiClient.instance.get(
        ApiSettings.placeInfo,
        authenticated: false,
      );

      final payload = _unwrapEnvelope(result['data']);

      if (payload is Map) {
        placeInfo = Map<String, dynamic>.from(payload);

        final queueConfig = placeInfo['queue'];

        if (queueConfig is Map &&
            queueConfig['enabled'] is bool) {
          _queueEnabled = queueConfig['enabled'] as bool;
        } else {
          _queueEnabled =
              _readBool(
                queueConfig,
                [
                  'enabled',
                  'is_enabled',
                  'queue_enabled',
                ],
              ) ??
                  _readBool(
                    placeInfo,
                    [
                      'queue_enabled',
                      'is_queue_enabled',
                    ],
                  );
        }

        _placeOpenNow = placeInfo['open_now'] is bool
            ? placeInfo['open_now'] as bool
            : null;

        placeInfoError = '';
        _placeInfoLoaded = true;
      } else {
        placeInfoError =
        'تعذر قراءة إعدادات المنشأة من الخادم.';
      }
    } catch (e) {
      placeInfoError = _message(e);
    } finally {
      _placeInfoLoading = false;
    }
  }

  bool? _readBool(
      dynamic source,
      List<String> keys,
      ) {
    if (source is! Map) return null;

    for (final key in keys) {
      final value = source[key];

      if (value is bool) return value;

      if (value is num && (value == 0 || value == 1)) {
        return value == 1;
      }

      if (value is String) {
        final normalized = value.trim().toLowerCase();

        if (normalized == 'true' ||
            normalized == '1' ||
            normalized == 'yes') {
          return true;
        }

        if (normalized == 'false' ||
            normalized == '0' ||
            normalized == 'no') {
          return false;
        }
      }
    }

    return null;
  }

  bool? get _effectiveQueueEnabled =>
      _queueEnabled ??
          _readBool(
            queue,
            [
              'enabled',
              'is_enabled',
              'queue_enabled',
            ],
          );

  bool? get _effectiveOpenNow =>
      _placeOpenNow ??
          _readBool(
            queue,
            [
              'is_open',
              'open_now',
              'queue_open',
              'accepting_tickets',
            ],
          );

  String? get _queueUnavailableReason {
    if (_effectiveQueueEnabled == false) {
      return 'الدور الحي غير مفعّل حاليًا في هذه المنشأة.';
    }

    if (_effectiveOpenNow == false) {
      return 'الاستقبال مغلق حاليًا. يمكنك أخذ رقم أثناء ساعات العمل فقط.';
    }

    return null;
  }

  String _message(Object error) {
    return error.toString().replaceFirst('Exception: ', '').trim();
  }

  Future<void> load({bool silent = false}) async {
    if (_requestRunning || !mounted) return;

    _requestRunning = true;

    setState(() {
      boardError = '';
      ticketError = '';

      if (!silent) {
        loading = true;
      }
    });

    try {
      // The place settings are the authoritative source for
      // queue.enabled and open_now.
      await _loadPlaceInfo(force: !silent);

      // The public queue and personal ticket are independent:
      // a personal-ticket error must not hide the public board.
      try {
        final result = await ApiClient.instance.get(
          ApiSettings.queue,
          authenticated: false,
        );

        final payload = _boardPayload(result['data']);

        if (payload != null && payload.isNotEmpty) {
          queue = payload;
        } else {
          queue = {};
          boardError =
          'وصل رد الدور من الخادم بصيغة غير متوقعة.';
        }
      } catch (e) {
        boardError = _message(e);
      }

      if (UserGetStorage().isLoggedIn) {
        await _refreshMyTicket();
      } else {
        ticket = null;
        ticketError = '';
      }
    } finally {
      _requestRunning = false;

      if (mounted) {
        setState(() {
          if (!silent) {
            loading = false;
          }
        });
      }
    }
  }

  /// Prevent overlapping personal-ticket requests.
  Future<bool> _refreshMyTicket() {
    final inFlight = _ticketRefreshFuture;

    if (inFlight != null) return inFlight;

    final future = _performTicketRefresh();
    _ticketRefreshFuture = future;

    return future.whenComplete(() {
      if (identical(_ticketRefreshFuture, future)) {
        _ticketRefreshFuture = null;
      }
    });
  }

  Future<bool> _performTicketRefresh() async {
    if (!UserGetStorage().isLoggedIn) {
      ticket = null;
      ticketError = '';
      return true;
    }

    final version = _ticketMutationVersion;

    if (mounted) {
      setState(() => ticketLoading = true);
    }

    try {
      final result = await ApiClient.instance.get(
        ApiSettings.myTicket,
        authenticated: true,
      );

      final payload = _mapPayload(result['data']);

      // data:null means that the user has no active ticket.
      // Ignore responses that started before a ticket mutation.
      if (version == _ticketMutationVersion) {
        ticket = payload != null && payload.isNotEmpty
            ? payload
            : null;

        ticketError = '';
      }

      return true;
    } catch (e) {
      if (version == _ticketMutationVersion) {
        ticketError = _message(e);
      }

      return false;
    } finally {
      if (mounted) {
        setState(() => ticketLoading = false);
      }
    }
  }

  dynamic _ticketId(Map<String, dynamic>? value) {
    return value?['id'] ??
        value?['ticket_id'] ??
        value?['queue_ticket_id'];
  }

  String _ticketStatus(Map<String, dynamic>? value) {
    return '${value?['status'] ?? value?['state'] ?? ''}'
        .trim()
        .toLowerCase();
  }

  bool get _hasActiveTicket {
    if (ticket == null || ticket!.isEmpty) return false;

    final status = _ticketStatus(ticket);

    if (const {
      'cancelled',
      'canceled',
      'expired',
      'completed',
      'served',
      'done',
    }.contains(status)) {
      return false;
    }

    return true;
  }

  Future<void> takeNumber() async {
    if (takingNumber || cancellingTicket) return;

    if (!UserGetStorage().isLoggedIn) {
      Get.to(
            () => LoginScreen(
          onAuthenticated: takeNumber,
        ),
      );
      return;
    }

    if (_hasActiveTicket) {
      Get.snackbar(
        'لديك رقم انتظار بالفعل',
        'يمكنك متابعة رقمك الحالي أو إلغاؤه قبل طلب رقم آخر.',
      );
      return;
    }

    setState(() => takingNumber = true);

    try {
      // Verify server state first to avoid creating a duplicate ticket.
      final verified = await _refreshMyTicket();

      if (!verified) {
        Get.snackbar(
          'تعذر التحقق من رقمك',
          ticketError.isEmpty
              ? 'لم نتمكن من معرفة ما إذا كان لديك رقم انتظار نشط. أعيدي المحاولة.'
              : ticketError,
        );
        return;
      }

      if (_hasActiveTicket) {
        Get.snackbar(
          'لديك رقم انتظار بالفعل',
          'تم استرجاع رقمك الحالي من الخادم.',
        );
        return;
      }

      final unavailableReason = _queueUnavailableReason;

      if (unavailableReason != null) {
        Get.snackbar(
          'الدور غير متاح',
          unavailableReason,
        );
        return;
      }

      final result = await ApiClient.instance.post(
        ApiSettings.queueTickets,
        {'service_id': null},
      );

      final created = _mapPayload(result['data']);
      final createdTicket = created;

      final createdLooksValid = createdTicket != null &&
          (_ticketId(createdTicket) != null ||
              createdTicket['label'] != null ||
              createdTicket['number'] != null);

      _ticketMutationVersion++;

      await load();

      if (!_hasActiveTicket && createdLooksValid) {
        ticket = createdTicket;

        if (mounted) {
          setState(() {});
        }
      }

      if (!_hasActiveTicket) {
        throw const ApiException(
          'استجاب الخادم لطلب أخذ الرقم لكن لم نتمكن من التحقق من رقم انتظار صالح. حدّثي الشاشة قبل إعادة المحاولة.',
        );
      }

      Get.snackbar(
        'تم أخذ الرقم',
        'تم تأكيد رقم الانتظار من الخادم.',
      );
    } catch (e) {
      Get.snackbar(
        'تعذر أخذ الرقم',
        _message(e),
      );
    } finally {
      if (mounted) {
        setState(() => takingNumber = false);
      }
    }
  }

  Future<void> cancelTicket() async {
    final id = _ticketId(ticket);

    if (id == null || cancellingTicket) {
      if (id == null) {
        Get.snackbar(
          'تعذر إلغاء الرقم',
          'لم يرجع الخادم معرّف رقم الانتظار. حدّثي البيانات أولًا.',
        );
      }
      return;
    }

    final accepted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إلغاء رقم الدور'),
        content: const Text(
          'هل تريدين إلغاء رقم الانتظار الحالي؟ لا يمكن التراجع عن هذه العملية بعد تأكيدها.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('العودة'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد الإلغاء'),
          ),
        ],
      ),
    );

    if (accepted != true || !mounted) return;

    setState(() => cancellingTicket = true);

    try {
      await ApiClient.instance.post(
        ApiSettings.cancelTicket(id),
      );

      _ticketMutationVersion++;

      // Only clear the ticket after the API confirms cancellation.
      ticket = null;

      if (mounted) {
        setState(() {});
      }

      await load();

      Get.snackbar(
        'تم إلغاء الرقم',
        'أكد الخادم إلغاء رقم الانتظار.',
      );
    } catch (e) {
      Get.snackbar(
        'تعذر إلغاء الرقم',
        _message(e),
      );
    } finally {
      if (mounted) {
        setState(() => cancellingTicket = false);
      }
    }
  }

  /// Convert API primitives, maps, and lists into readable display text.
  /// An empty now_serving list is not displayed as [].
  String _displayValue(
      dynamic current, {
        required String emptyListLabel,
      }) {
    if (current == null) return '—';

    if (current is List) {
      if (current.isEmpty) return emptyListLabel;

      final values = current
          .map(
            (item) => _displayValue(
          item,
          emptyListLabel: emptyListLabel,
        ),
      )
          .where(
            (item) =>
        item.isNotEmpty &&
            item != '—' &&
            item != emptyListLabel,
      )
          .toList();

      return values.isEmpty
          ? emptyListLabel
          : values.join('، ');
    }

    if (current is Map) {
      final map = Map<String, dynamic>.from(current);

      for (final key in [
        'label',
        'number',
        'ticket_number',
        'now_serving_label',
        'current_number',
        'value',
        'display',
        'name',
        'code',
        'title',
      ]) {
        final nested = map[key];

        if (nested != null &&
            nested is! Map &&
            nested is! List) {
          final text = nested.toString().trim();

          if (text.isNotEmpty) return text;
        }
      }

      for (final key in [
        'ticket',
        'current',
        'now_serving',
        'serving',
        'data',
      ]) {
        if (map[key] != null) {
          final text = _displayValue(
            map[key],
            emptyListLabel: emptyListLabel,
          );

          if (text.isNotEmpty && text != '—') {
            return text;
          }
        }
      }

      return '—';
    }

    if (current is bool) {
      return current ? 'نعم' : 'لا';
    }

    final text = current.toString().trim();

    return text.isEmpty ? '—' : text;
  }

  String value(
      List<String> keys, {
        String fallback = '—',
        String emptyListLabel = '—',
      }) {
    for (final key in keys) {
      if (!queue.containsKey(key)) continue;

      final current = queue[key];

      if (current == null) continue;

      return _displayValue(
        current,
        emptyListLabel: emptyListLabel,
      );
    }

    return fallback;
  }

  String get _servingValue => value(
    [
      'now_serving_label',
      'now_serving',
      'current_number',
      'serving_now',
    ],
    fallback: '—',
    emptyListLabel: 'لا أحد الآن',
  );

  String get _waitingValue => value(
    [
      'waiting_count',
      'waiting',
      'people_waiting',
      'queue_length',
    ],
    fallback: '—',
    emptyListLabel: '0',
  );

  String get _estimatedWaitValue {
    final raw = _firstQueueValue([
      'estimated_wait_minutes',
      'estimated_wait',
      'wait_minutes',
    ]);

    if (raw == null) return '—';

    final text = _displayValue(
      raw,
      emptyListLabel: '',
    );

    if (text.isEmpty || text == '—') return '—';

    if (RegExp(
      r'دقيقة|دقائق|\bmin(?:ute)?s?\b|\bد\b',
      caseSensitive: false,
    ).hasMatch(text)) {
      return text;
    }

    return '$text د';
  }

  dynamic _firstQueueValue(List<String> keys) {
    for (final key in keys) {
      if (queue[key] != null) return queue[key];
    }

    return null;
  }

  String get _queueStatusText {
    final unavailable = _queueUnavailableReason;

    if (unavailable != null) return unavailable;

    final serverStatus = value(
      [
        'status_label',
        'queue_status_label',
        'label',
        'message',
      ],
      fallback: '',
    );

    if (serverStatus.isNotEmpty &&
        serverStatus != '—') {
      return serverStatus;
    }

    return 'تم تحميل معلومات الدور من الخادم';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios),
        onPressed: () => Navigator.pop(context),
      ),
      title: const Text('الدور الحي'),
      actions: [
        IconButton(
          tooltip: 'تحديث البيانات',
          onPressed: loading ? null : load,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    ),
    body: loading && queue.isEmpty && boardError.isEmpty
        ? const LoadingState(
      label: 'جارٍ تحميل لوحة الدور...',
    )
        : boardError.isNotEmpty &&
        queue.isEmpty &&
        !_hasActiveTicket
        ? ErrorState(
      message: boardError,
      onRetry: () => load(),
    )
        : RefreshIndicator(
      onRefresh: () => load(),
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          if (boardError.isNotEmpty)
            _inlineNotice(
              boardError,
              onRetry: () => load(),
              danger: true,
            ),
          const Text(
            'متابعة الدور في العيادة',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'تُحدّث اللوحة تلقائيًا كل 20 ثانية أثناء فتح هذه الشاشة.',
            textAlign: TextAlign.right,
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  AppColors.mint,
                  Color(0xFFE9FFF8),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: AppColors.line,
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _metric(
                        'يُخدم الآن',
                        _servingValue,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 48,
                      color: AppColors.action
                          .withValues(alpha: .18),
                    ),
                    Expanded(
                      child: _metric(
                        'بانتظار الدور',
                        _waitingValue,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 48,
                      color: AppColors.action
                          .withValues(alpha: .18),
                    ),
                    Expanded(
                      child: _metric(
                        'الانتظار المتوقع',
                        _estimatedWaitValue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _queueStatusText,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color:
                      _queueUnavailableReason != null
                          ? AppColors.danger
                          : AppColors.mintDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (ticketError.isNotEmpty)
            _inlineNotice(
              'تعذّر تحديث رقمك الشخصي: $ticketError',
              onRetry: () async {
                final ok =
                await _refreshMyTicket();

                if (mounted && !ok) {
                  setState(() {});
                }
              },
              danger: true,
            ),
          if (ticketLoading &&
              UserGetStorage().isLoggedIn)
            const Padding(
              padding: EdgeInsets.symmetric(
                vertical: 8,
              ),
              child: LinearProgressIndicator(
                minHeight: 2,
              ),
            ),
          if (_hasActiveTicket)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    AppColors.action,
                    AppColors.mintDark,
                  ],
                ),
                borderRadius:
                BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.end,
                children: [
                  const Text(
                    'رقم انتظارك',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${ticket!['label'] ?? ticket!['number'] ?? ticket!['ticket_number'] ?? '—'}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'أمامك ${ticket!['ahead'] ?? ticket!['people_ahead'] ?? '—'} • انتظار متوقع ${ticket!['estimated_wait_minutes'] ?? ticket!['estimated_wait'] ?? '—'} دقيقة',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Colors.white,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: cancellingTicket
                        ? null
                        : cancelTicket,
                    icon: cancellingTicket
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child:
                      CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                        : const Icon(
                      Icons.close_rounded,
                    ),
                    label: const Text(
                      'إلغاء رقم الانتظار',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (_queueUnavailableReason != null)
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(
                Icons.event_busy_rounded,
              ),
              label: Text(
                _effectiveQueueEnabled == false
                    ? 'الدور الحي غير مفعّل'
                    : 'الاستقبال مغلق حاليًا',
              ),
            )
          else if (!UserGetStorage().isLoggedIn)
              FilledButton.icon(
                onPressed: takeNumber,
                icon: const Icon(Icons.login_rounded),
                label: const Text(
                  'سجّلي الدخول لأخذ رقم',
                ),
              )
            else
              FilledButton.icon(
                onPressed:
                takingNumber || ticketLoading
                    ? null
                    : takeNumber,
                icon: takingNumber
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child:
                  CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(
                  Icons.confirmation_number_outlined,
                ),
                label: Text(
                  takingNumber
                      ? 'جارٍ تأكيد رقمك...'
                       : 'خذ رقمًا الآن',
                ),
              ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.palePink,
              borderRadius:
              BorderRadius.circular(17),
            ),
            child: Row(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.action,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    _queueUnavailableReason ??
                        'تُعرض بيانات الدور من الخادم مباشرة. لا يُعتمد أخذ الرقم أو إلغاؤه إلا بعد تأكيد الخادم.',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: AppColors.ink,
                      fontSize: 12,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _inlineNotice(
      String message, {
        required Future<void> Function() onRetry,
        bool danger = false,
      }) =>
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: danger
              ? AppColors.dangerSoft
              : AppColors.successSoft,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                message,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: danger
                      ? AppColors.danger
                      : AppColors.success,
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
            IconButton(
              onPressed: onRetry,
              icon: Icon(
                Icons.refresh_rounded,
                color: danger
                    ? AppColors.danger
                    : AppColors.success,
              ),
            ),
          ],
        ),
      );

  Widget _metric(String label, String text) => Column(
    children: [
      Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w900,
          color: AppColors.ink,
        ),
      ),
      const SizedBox(height: 5),
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.muted,
          height: 1.3,
        ),
      ),
    ],
  );
}
