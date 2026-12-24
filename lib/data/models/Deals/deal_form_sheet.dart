// ✅ القسم 3: فورم "Add another deal" و "Add referral"

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_cubit.dart';
import 'package:homewalkers_app/data/models/Deals/linked_leads_model.dart';
import 'package:intl/intl.dart';

class DealFormSheet extends StatefulWidget {
  final LinkedLeadsCubit cubit;
  final bool isReferral;

  const DealFormSheet({
    super.key,
    required this.cubit,
    required this.isReferral,
  });

  @override
  State<DealFormSheet> createState() => _DealFormSheetState();
}

class _DealFormSheetState extends State<DealFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _notes = TextEditingController();
  final _price = TextEditingController();
  final _unit = TextEditingController();
  final _commission = TextEditingController();
  final _cashback = TextEditingController();

  List<DealProject> _projects = [];
  String? _projectId; // null = مشروع الليد الأصلي
  DateTime? _date; // null = دلوقتي
  bool _closedDeal = false; // للـ referral بس
  bool _saving = false;
  String? _error;

  bool get _showDeal => !widget.isReferral || _closedDeal;

  Future<void> _pickProject() async {
    FocusScope.of(context).unfocus();
    var query = '';

    final picked = await showDialog<String>(
      context: context,
      builder:
          (dialogContext) => StatefulBuilder(
            builder: (dialogContext, setDialogState) {
              final results =
                  _projects
                      .where(
                        (p) => p.name.toLowerCase().contains(
                          query.trim().toLowerCase(),
                        ),
                      )
                      .toList();

              return Dialog(
                insetPadding: EdgeInsets.all(16.w),
                child: Padding(
                  padding: EdgeInsets.all(12.w),
                  child: Column(
                    children: [
                      TextField(
                        autofocus: true,
                        decoration: const InputDecoration(
                          hintText: "Search projects",
                          prefixIcon: Icon(Icons.search),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) => setDialogState(() => query = v),
                      ),
                      ListTile(
                        title: const Text("Lead's project (default)"),
                        onTap: () => Navigator.pop(dialogContext, ''),
                      ),
                      const Divider(height: 1),
                      Expanded(
                        child:
                            results.isEmpty
                                ? const Center(child: Text("No projects found"))
                                : ListView.builder(
                                  itemCount: results.length,
                                  itemBuilder:
                                      (_, i) => ListTile(
                                        title: Text(results[i].name),
                                        onTap:
                                            () => Navigator.pop(
                                              dialogContext,
                                              results[i].id,
                                            ),
                                      ),
                                ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );

    // null = قفل الـ dialog من غير اختيار
    if (picked != null && mounted) {
      setState(() => _projectId = picked.isEmpty ? null : picked);
    }
  }

  @override
  void initState() {
    super.initState();
    widget.cubit.api
        .fetchProjects()
        .then((list) {
          if (mounted) setState(() => _projects = list);
        })
        .catchError((_) {}); // المشروع اختياري
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _email,
      _notes,
      _price,
      _unit,
      _commission,
      _cashback,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  num? _toNum(String text) => num.tryParse(text.trim().replaceAll(',', ''));

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final body = <String, dynamic>{
      if (widget.isReferral) ...{
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        if (_email.text.trim().isNotEmpty) 'email': _email.text.trim(),
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      },
      if (_projectId != null) 'project': _projectId,
      // لو مفيش صفقة مع الـ referral مابنبعتش أي مفتاح منها
      if (_showDeal) ...{
        'unitPrice': _toNum(_price.text),
        'unitNumber': _unit.text.trim(),
        'commissionRatio': _toNum(_commission.text),
        'cashbackRatio': _toNum(_cashback.text) ?? 0,
        if (_date != null) 'date': DateFormat('yyyy-MM-dd').format(_date!),
        if (!widget.isReferral && _notes.text.trim().isNotEmpty)
          'note': _notes.text.trim(),
      },
    };

    final error =
        widget.isReferral
            ? await widget.cubit.addReferral(body)
            : await widget.cubit.addDeal(body);

    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    TextInputType? type,
    int? maxLength,
    String? Function(String)? validator,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        maxLength: maxLength,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
        validator:
            validator == null ? null : (v) => validator((v ?? '').trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const number = TextInputType.numberWithOptions(decimal: true);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16.w,
        16.h,
        16.w,
        MediaQuery.of(context).viewInsets.bottom + 16.h,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.isReferral ? "Add referral" : "Add another deal",
                style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 12.h),
              if (widget.isReferral) ...[
                _field(
                  _name,
                  "Name *",
                  validator: (v) => v.isEmpty ? "Name is required" : null,
                ),
                _field(
                  _phone,
                  "Phone *",
                  type: TextInputType.phone,
                  validator:
                      (v) =>
                          v.replaceAll(RegExp(r'\D'), '').length < 7
                              ? "Enter a valid phone number"
                              : null,
                ),
                _field(_email, "Email", type: TextInputType.emailAddress),
                _field(_notes, "Notes", maxLength: 1000),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("He already closed a deal"),
                  value: _closedDeal,
                  onChanged: (v) => setState(() => _closedDeal = v),
                ),
              ],
              InkWell(
                onTap: _pickProject,
                child: InputDecorator(
                  isEmpty: _projectId == null,
                  decoration: const InputDecoration(
                    labelText: "Project (default: lead's project)",
                    border: OutlineInputBorder(),
                    suffixIcon: Icon(Icons.search),
                  ),
                  child: Text(
                    _projects
                        .where((p) => p.id == _projectId)
                        .map((p) => p.name)
                        .join(),
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              if (_showDeal) ...[
                _field(
                  _price,
                  "Unit price *",
                  type: number,
                  validator:
                      (v) =>
                          (_toNum(v) ?? 0) <= 0
                              ? "Enter a valid unit price"
                              : null,
                ),
                _field(
                  _unit,
                  "Unit number *",
                  maxLength: 80,
                  validator: (v) => v.isEmpty ? "Enter unit number" : null,
                ),
                _field(
                  _commission,
                  "Commission ratio % *",
                  type: number,
                  validator: (v) {
                    final n = _toNum(v) ?? 0;
                    return n <= 0 || n > 100 ? "Between 0 and 100" : null;
                  },
                ),
                _field(
                  _cashback,
                  "Cashback ratio % (of commission)",
                  type: number,
                  validator: (v) {
                    if (v.isEmpty) return null;
                    final n = _toNum(v);
                    return n == null || n < 0 || n > 100
                        ? "Between 0 and 100"
                        : null;
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today),
                  title: Text(
                    _date == null
                        ? "Deal date: now"
                        : DateFormat('yyyy-MM-dd').format(_date!),
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                ),
                if (!widget.isReferral) _field(_notes, "Note", maxLength: 500),
              ],
              if (_error != null)
                Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child:
                      _saving
                          ? SizedBox(
                            width: 20.w,
                            height: 20.h,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                          : const Text("Save"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
