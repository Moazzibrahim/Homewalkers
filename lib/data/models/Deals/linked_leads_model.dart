// ✅ القسم 3: موديل رد GET /linked-leads/:id

num _num(dynamic v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
String _str(dynamic v) => v?.toString() ?? '';

class LinkedLeadsData {
  final bool canAdd; // الليد Done Deal/EOI واليوزر دوره يسمح
  final bool canRemove; // مسح صفقة إضافية (Admin)
  final String? reason;
  final List<Deal> deals; // أول عنصر هو الصفقة الأساسية
  final DealTotals totals;
  final LinkedLead? parent; // الليد الأصلي لو ده referral
  final List<LinkedLead> linked;

  const LinkedLeadsData({
    this.canAdd = false,
    this.canRemove = false,
    this.reason,
    this.deals = const [],
    this.totals = const DealTotals(),
    this.parent,
    this.linked = const [],
  });

  factory LinkedLeadsData.fromJson(Map<String, dynamic> json) =>
      LinkedLeadsData(
        canAdd: json['canAdd'] == true,
        canRemove: json['canRemove'] == true,
        reason: json['reason']?.toString(),
        deals: [
          for (final d in (json['deals'] as List? ?? []))
            Deal.fromJson(Map<String, dynamic>.from(d)),
        ],
        totals: DealTotals.fromJson(
          Map<String, dynamic>.from(json['totals'] ?? {}),
        ),
        parent:
            json['parent'] is Map
                ? LinkedLead.fromJson(Map<String, dynamic>.from(json['parent']))
                : null,
        linked: [
          for (final l in (json['linked'] as List? ?? []))
            LinkedLead.fromJson(Map<String, dynamic>.from(l)),
        ],
      );
}

class Deal {
  final String id;
  final bool main;
  final String unitNumber;
  final num unitPrice;
  final num commissionRatio;
  final num commissionMoney;
  final num cashbackRatio;
  final num cashbackMoney;
  final String project;
  final DateTime? date;
  final String note;
  final String addedBy;

  Deal.fromJson(Map<String, dynamic> json)
    : id = _str(json['_id']),
      main = json['main'] == true,
      unitNumber = _str(json['unitNumber']),
      unitPrice = _num(json['unitPrice']),
      commissionRatio = _num(json['commissionRatio']),
      commissionMoney = _num(json['commissionMoney']),
      cashbackRatio = _num(json['cashbackRatio']),
      cashbackMoney = _num(json['cashbackMoney']),
      project = _str(json['project']),
      date = DateTime.tryParse(_str(json['date'])),
      note = _str(json['note']),
      addedBy = _str(json['addedBy']);
}

class DealTotals {
  final num count;
  final num unitPrice;
  final num commissionMoney;
  final num cashbackMoney;

  const DealTotals({
    this.count = 0,
    this.unitPrice = 0,
    this.commissionMoney = 0,
    this.cashbackMoney = 0,
  });

  DealTotals.fromJson(Map<String, dynamic> json)
    : count = _num(json['count']),
      unitPrice = _num(json['unitPrice']),
      commissionMoney = _num(json['commissionMoney']),
      cashbackMoney = _num(json['cashbackMoney']);
}

class LinkedLead {
  final String id;
  final String name; // "Not received yet" لو الليد مقفول
  final String phone;
  final String stage;
  final String sales;
  final String project;
  final bool isDeal;
  final num unitPrice;
  final String reason; // referral | another_deal (داتا قديمة)

  LinkedLead.fromJson(Map<String, dynamic> json)
    : id = _str(json['_id']),
      name = _str(json['name']),
      phone = _str(json['phone']),
      stage = _str(json['stage']),
      sales = _str(json['sales']),
      project = _str(json['project']),
      isDeal = json['isDeal'] == true,
      unitPrice = _num(json['unitPrice']),
      reason = _str(json['reason']);
}

class DealProject {
  final String id;
  final String name;

  DealProject.fromJson(Map<String, dynamic> json)
    : id = _str(json['_id']),
      name = _str(json['name']);
}

class LinkedStats {
  final num moreDeals;
  final num extraDeals;
  final num extraValue;
  final num referral;

  LinkedStats.fromJson(Map<String, dynamic> json)
    : moreDeals = _num(json['moreDeals']),
      extraDeals = _num(json['extraDeals']),
      extraValue = _num(json['extraValue']),
      referral = _num(json['referral']);
}