// ignore_for_file: use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homewalkers_app/core/constants/constants.dart';
import 'package:homewalkers_app/data/data_sources/get_all_lead_comments.dart';
import 'package:homewalkers_app/data/data_sources/marketer/edit_lead_api_service.dart';
import 'package:homewalkers_app/presentation/viewModels/Marketer/leads/cubit/edit_lead/lead_reeive_cubit.dart';

/// الليد المقفول بيرجع تليفونه "••••••••" (ده بيغنينا عن حقل locked في كل موديل)
bool isMaskedPhone(String? phone) => phone?.contains('•') == true;

void showLockedSelectionMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text("Receive the selected leads first")),
  );
}

/// Dialog استلام ليد واحد. بيرجع true لو الاستلام نجح
Future<bool> confirmReceiveLead(BuildContext context, String leadId) async {
  final messenger = ScaffoldMessenger.of(context);
  bool loading = false;

  final result = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder:
        (dialogContext) => StatefulBuilder(
          builder:
              (_, setS) => AlertDialog(
                title: const Text("Confirmation"),
                content: const Text("Are you sure to receive this lead?"),
                actions: [
                  TextButton(
                    onPressed:
                        loading
                            ? null
                            : () => Navigator.pop(dialogContext, false),
                    child: const Text("Cancel"),
                  ),
                  TextButton(
                    onPressed:
                        loading
                            ? null
                            : () async {
                              setS(() => loading = true);
                              try {
                                await EditLeadApiService().editLeadAssignValue(
                                  userId: leadId,
                                  assign: false,
                                );
                                Navigator.pop(dialogContext, true);
                              } catch (e) {
                                Navigator.pop(dialogContext, false);
                                messenger.showSnackBar(
                                  SnackBar(content: Text(e.toString())),
                                );
                              }
                            },
                    child:
                        loading
                            ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                            : const Text("Receive"),
                  ),
                ],
              ),
        ),
  );
  return result ?? false;
}

/// محتوى الكارت المقفول: رسالة + زرار Receive بس
class LockedLeadHint extends StatelessWidget {
  final VoidCallback onReceive;
  const LockedLeadHint({super.key, required this.onReceive});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            "Receive this lead first",
            style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600),
          ),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Constants.maincolor),
          onPressed: onReceive,
          icon: const Icon(Icons.download, color: Colors.white),
          label: const Text("Receive", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

/// ✅ 1.2: بيلف شاشة التفاصيل ويعرض شاشة Receive لو الليد مقفول
/// (مثلاً لو الشاشة اتفتحت من notification)
class LeadReceiveGate extends StatefulWidget {
  final String leadId;
  final String? leadPhone;
  final Widget child;

  const LeadReceiveGate({
    super.key,
    required this.leadId,
    required this.child,
    this.leadPhone,
  });

  @override
  State<LeadReceiveGate> createState() => _LeadReceiveGateState();
}

class _LeadReceiveGateState extends State<LeadReceiveGate> {
  late bool _locked = isMaskedPhone(widget.leadPhone);

  @override
  void initState() {
    super.initState();
    if (!_locked) _checkServer();
  }

  Future<void> _checkServer() async {
    final locked = await GetAllLeadCommentsApiService().isLeadLocked(
      widget.leadId,
    );
    if (locked && mounted) setState(() => _locked = true);
  }

  Future<void> _receive() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final received = await confirmReceiveLead(context, widget.leadId);
    if (!received || !mounted) return;
    // بيانات الشاشة لسه مخفية، فنرجع للقايمة وهي تتحدث
    messenger.showSnackBar(
      const SnackBar(content: Text("Lead received, open it again")),
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) return widget.child;

    return Scaffold(
      appBar: AppBar(title: const Text("Lead Details")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                "Receive this lead first to open it and add comments",
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Constants.maincolor,
                ),
                onPressed: _receive,
                icon: const Icon(Icons.download, color: Colors.white),
                label: const Text(
                  "Receive Lead",
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ✅ 1.3 + 1.4: زرار "Receive all (N)" و "Receive selected (n)"
class LeadReceiveBar extends StatefulWidget {
  final List<String> selectedLockedIds;
  final VoidCallback onReceived;
  final int refreshToken; // لما يتغير العداد بيتحمل من جديد

  const LeadReceiveBar({
    super.key,
    required this.selectedLockedIds,
    required this.onReceived,
    this.refreshToken = 0,
  });

  @override
  State<LeadReceiveBar> createState() => _LeadReceiveBarState();
}

class _LeadReceiveBarState extends State<LeadReceiveBar> {
  final LeadReceiveCubit _cubit = LeadReceiveCubit(LeadReceiveApiService());

  @override
  void initState() {
    super.initState();
    _cubit.loadPendingCount();
  }

  @override
  void didUpdateWidget(LeadReceiveBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _cubit.loadPendingCount();
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _receive({List<String>? ids}) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text("Confirmation"),
            content: Text(
              ids == null
                  ? "Receive all ${_cubit.state.pending} pending leads?"
                  : "Receive ${ids.length} selected leads?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text("Receive"),
              ),
            ],
          ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final result =
          ids == null
              ? await _cubit.receiveAll()
              : await _cubit.receiveSelected(ids);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            "Received ${result.received}"
            "${result.skipped > 0 ? ', skipped ${result.skipped}' : ''}",
          ),
        ),
      );
      if (mounted) widget.onReceived();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LeadReceiveCubit, LeadReceiveState>(
      bloc: _cubit,
      builder: (context, state) {
        final ids = widget.selectedLockedIds;
        if (state.pending == 0 && ids.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              if (ids.isNotEmpty)
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        state.isReceiving ? null : () => _receive(ids: ids),
                    child: Text("Receive selected (${ids.length})"),
                  ),
                ),
              if (ids.isNotEmpty && state.pending > 0) const SizedBox(width: 8),
              if (state.pending > 0)
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Constants.maincolor,
                    ),
                    onPressed: state.isReceiving ? null : () => _receive(),
                    child: Text(
                      "Receive all (${state.pending})",
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}