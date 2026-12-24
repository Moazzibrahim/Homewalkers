// ignore_for_file: non_constant_identifier_names

class CrmLeadsResponse {
  bool? success;
  String? message;
  CrmData? data;

  CrmLeadsResponse({this.success, this.message, this.data});

  factory CrmLeadsResponse.fromJson(Map<String, dynamic> json) {
    return CrmLeadsResponse(
      success: json['success'],
      message: json['message'],
      data: json['data'] != null ? CrmData.fromJson(json['data']) : null,
    );
  }
}

class CrmData {
  List<LeadManager>? leads;
  Pagination? pagination;
  Summary? summary;

  CrmData({this.leads, this.pagination, this.summary});

  factory CrmData.fromJson(Map<String, dynamic> json) {
    return CrmData(
      leads:
          json['leads'] is List
              ? (json['leads'] as List)
                  .map((e) => LeadManager.fromJson(e))
                  .toList()
              : [],

      pagination:
          json['pagination'] is Map<String, dynamic>
              ? Pagination.fromJson(json['pagination'])
              : null,

      summary:
          json['summary'] is Map<String, dynamic>
              ? Summary.fromJson(json['summary'])
              : null,
    );
  }
}

bool? parseNullableBool(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;
  if (value is String) {
    return value.toLowerCase() == 'true';
  }
  if (value is num) return value != 0;
  return null;
}

class LeadManager {
  String? id;
  String? name;
  String? leadisactive;
  String? whatsappnumber;
  String? phonenumber2;
  String? jobdescription;
  String? email;
  String? phone;

  Project? project;
  Sales? sales;

  bool? assign;
  bool? ignoredublicate;

  Channel? chanel;
  CommunicationWay? communicationway;

  String? leedtype;
  bool? assigntype;
  bool? resetcreationdate;

  num? budget;
  num? revenue;
  num? unitPrice;
  num? commissionratio;
  num? commissionmoney;
  num? cashbackratio;
  num? cashbackmoney;

  String? unitnumber;

  String? stagedateupdated;
  String? lastdateassign;
  String? lastcommentdate;

  SimpleUser? addby;
  SimpleUser? updatedby;

  Campaign? campaign;

  num? duplicateCount;
  num? relatedLeadsCount;

  List<LeadVersion>? allVersions;

  num? totalSubmissions;

  String? date;
  String? createdAt;
  String? updatedAt;

  Stage? stage;

  String? lastStageDateUpdated;

  bool? data;
  bool? transferefromdata;
  String? question1_text;
  String? question1_answer;
  String? question2_text;
  String? question2_answer;
  String? question3_text;
  String? question3_answer;
  String? question4_text;
  String? question4_answer;
  String? question5_text;
  String? question5_answer;
  bool? hidesalesnameonleadcomments;
  List<dynamic> moreDeals;
  String? linkedTo;
  String? linkedReason;
  String? linkedAt;

  LeadManager({
    this.id,
    this.name,
    this.moreDeals = const [],
    this.linkedTo,
    this.linkedReason,
    this.linkedAt,
  });

  factory LeadManager.fromJson(Map<String, dynamic> json) {
    return LeadManager(id: json['_id'], name: json['name'])
      ..leadisactive = json['leadisactive']
      ..whatsappnumber = json['whatsappnumber']
      ..phonenumber2 = json['phonenumber2']
      ..jobdescription = json['jobdescription']
      ..email = json['email']
      ..phone = json['phone']
      ..project =
          json['project'] != null ? Project.fromJson(json['project']) : null
      ..sales = json['sales'] != null ? Sales.fromJson(json['sales']) : null
      ..assign = parseNullableBool(json['assign'])
      ..ignoredublicate = parseNullableBool(json['ignoredublicate'])
      ..assigntype = parseNullableBool(json['assigntype'])
      ..resetcreationdate = parseNullableBool(json['resetcreationdate'])
      ..data = parseNullableBool(json['data'])
      ..transferefromdata = parseNullableBool(json['transferefromdata'])
      ..chanel =
          json['chanel'] != null ? Channel.fromJson(json['chanel']) : null
      ..communicationway =
          json['communicationway'] != null
              ? CommunicationWay.fromJson(json['communicationway'])
              : null
      ..leedtype = json['leedtype']
      ..budget = json['budget']
      ..revenue = json['revenue']
      ..unitPrice = json['unit_price']
      ..commissionratio = json['commissionratio']
      ..commissionmoney = json['commissionmoney']
      ..cashbackratio = json['cashbackratio']
      ..cashbackmoney = json['cashbackmoney']
      ..unitnumber = json['unitnumber']
      ..stagedateupdated = json['stagedateupdated']
      ..lastdateassign = json['lastdateassign']
      ..lastcommentdate = json['lastcommentdate']
      ..addby =
          json['addby'] != null ? SimpleUser.fromJson(json['addby']) : null
      ..updatedby =
          json['updatedby'] != null
              ? SimpleUser.fromJson(json['updatedby'])
              : null
      ..campaign =
          json['campaign'] != null ? Campaign.fromJson(json['campaign']) : null
      ..duplicateCount = json['duplicateCount']
      ..relatedLeadsCount = json['relatedLeadsCount']
      ..allVersions =
          json['allVersions'] is List
              ? (json['allVersions'] as List)
                  .map((e) => LeadVersion.fromJson(e))
                  .toList()
              : json['allVersions'] is Map
              ? [LeadVersion.fromJson(json['allVersions'])]
              : []
      ..totalSubmissions = json['totalSubmissions']
      ..date = json['date']
      ..createdAt = json['createdAt']
      ..updatedAt = json['updatedAt']
      ..stage = json['stage'] != null ? Stage.fromJson(json['stage']) : null
      ..lastStageDateUpdated = json['last_stage_date_updated']
      ..question1_text = json['question1_text']
      ..question1_answer = json['question1_answer']
      ..question2_text = json['question2_text']
      ..question2_answer = json['question2_answer']
      ..question3_text = json['question3_text']
      ..question3_answer = json['question3_answer']
      ..question4_text = json['question4_text']
      ..question4_answer = json['question4_answer']
      ..question5_text = json['question5_text']
      ..question5_answer = json['question5_answer']
      ..hidesalesnameonleadcomments = json['hidesalesnameonleadcomments']
      ..moreDeals =
          json['moreDeals'] is List ? List<dynamic>.from(json['moreDeals']) : []
      ..linkedTo = json['linkedTo']?.toString()
      ..linkedReason = json['linkedReason']?.toString()
      ..linkedAt = json['linkedAt']?.toString();
  }
}

class FcmToken {
  final String? id;
  final String? token;
  final String? deviceId;
  final String? platform;
  final String? createdAt;
  final String? lastUsed;

  FcmToken({
    this.id,
    this.token,
    this.deviceId,
    this.platform,
    this.createdAt,
    this.lastUsed,
  });

  factory FcmToken.fromJson(Map<String, dynamic> json) {
    return FcmToken(
      id: json['_id'],
      token: json['token'],
      deviceId: json['deviceId'],
      platform: json['platform'],
      createdAt: json['createdAt'],
      lastUsed: json['lastUsed'],
    );
  }
}

class Project {
  String? id;
  String? name;
  Developer? developer;
  City? city;
  num? startprice;

  Project({this.id, this.name});

  factory Project.fromJson(Map<String, dynamic> json) {
    return Project(id: json['_id'], name: json['name'])
      ..developer =
          json['developer'] != null
              ? Developer.fromJson(json['developer'])
              : null
      ..city = json['city'] != null ? City.fromJson(json['city']) : null
      ..startprice = json['startprice'];
  }
}

class Developer {
  String? id;
  String? name;

  Developer({this.id, this.name});

  factory Developer.fromJson(Map<String, dynamic> json) =>
      Developer(id: json['_id'], name: json['name']);
}

class City {
  String? id;
  String? name;

  City({this.id, this.name});

  factory City.fromJson(Map<String, dynamic> json) =>
      City(id: json['_id'], name: json['name']);
}

class Sales {
  String? id;
  String? name;
  List<City>? city;
  SalesUser? userlog;
  SalesUser? teamleader;
  SalesUser? manager;

  Sales({this.id, this.name});

  factory Sales.fromJson(Map<String, dynamic> json) {
    return Sales(id: json['_id'], name: json['name'])
      ..city =
          json['city'] is List
              ? (json['city'] as List).map((e) => City.fromJson(e)).toList()
              : json['city'] is Map
              ? [City.fromJson(json['city'])]
              : []
      ..userlog =
          json['userlog'] != null ? SalesUser.fromJson(json['userlog']) : null
      ..teamleader =
          json['teamleader'] != null
              ? SalesUser.fromJson(json['teamleader'])
              : null
      ..manager =
          json['Manager'] != null ? SalesUser.fromJson(json['Manager']) : null;
  }
}

class SalesUser {
  String? id;
  String? name;
  String? email;
  String? phone;
  String? profileImg;
  String? role;
  String? fcmToken;
  List<FcmToken>? fcmTokens;

  SalesUser({this.id, this.name, this.fcmTokens});

  factory SalesUser.fromJson(Map<String, dynamic> json) =>
      SalesUser(id: json['_id'], name: json['name'])
        ..email = json['email']
        ..phone = json['phone']
        ..profileImg = json['profileImg']
        ..role = json['role']
        ..fcmToken = json['fcmToken']
        ..fcmTokens =
            json['fcmTokens'] is List
                ? (json['fcmTokens'] as List)
                    .map((e) => FcmToken.fromJson(e))
                    .toList()
                : [];
}

class Channel {
  String? id;
  String? name;
  String? code;

  Channel({this.id, this.name});

  factory Channel.fromJson(Map<String, dynamic> json) =>
      Channel(id: json['_id'], name: json['name'])..code = json['code'];
}

class CommunicationWay {
  String? id;
  String? name;

  CommunicationWay({this.id, this.name});

  factory CommunicationWay.fromJson(Map<String, dynamic> json) =>
      CommunicationWay(id: json['_id'], name: json['name']);
}

class Campaign {
  String? id;
  String? campainName;
  String? date;
  num? cost;
  bool? isactivate;
  SimpleUser? addby;
  SimpleUser? updatedby;

  Campaign({this.id});

  factory Campaign.fromJson(Map<String, dynamic> json) =>
      Campaign(id: json['_id'])
        ..campainName = json['CampainName']
        ..date = json['Date']
        ..cost = json['Cost']
        ..isactivate = parseNullableBool(json['isactivate'])
        ..addby =
            json['addby'] != null ? SimpleUser.fromJson(json['addby']) : null
        ..updatedby =
            json['updatedby'] != null
                ? SimpleUser.fromJson(json['updatedby'])
                : null;
}

class SimpleUser {
  String? id;
  String? name;
  String? email;
  String? role;

  SimpleUser({this.id, this.name});

  factory SimpleUser.fromJson(Map<String, dynamic> json) =>
      SimpleUser(id: json['_id'], name: json['name'])
        ..email = json['email']
        ..role = json['role'];
}

class LeadVersion {
  String? name;
  String? email;
  String? phone;
  Project? project;
  Channel? chanel;
  Campaign? campaign;
  String? leedtype;
  CommunicationWay? communicationway;
  SimpleUser? addby;
  String? recordedAt;
  num? versionNumber;

  LeadVersion({this.name});

  factory LeadVersion.fromJson(Map<String, dynamic> json) =>
      LeadVersion(name: json['name'])
        ..email = json['email']
        ..phone = json['phone']
        ..project =
            json['project'] != null ? Project.fromJson(json['project']) : null
        ..chanel =
            json['chanel'] != null ? Channel.fromJson(json['chanel']) : null
        ..campaign =
            json['campaign'] != null
                ? Campaign.fromJson(json['campaign'])
                : null
        ..leedtype = json['leedtype']
        ..communicationway =
            json['communicationway'] != null
                ? CommunicationWay.fromJson(json['communicationway'])
                : null
        ..addby =
            json['addby'] != null ? SimpleUser.fromJson(json['addby']) : null
        ..recordedAt = json['recordedAt']
        ..versionNumber = json['versionNumber'];
}

class Pagination {
  num? currentPage;
  num? limit;
  num? totalPages;
  num? totalItems;
  bool? hasNextPage;
  bool? hasPrevPage;
  num? nextPage;

  Pagination();

  factory Pagination.fromJson(Map<String, dynamic> json) =>
      Pagination()
        ..currentPage = json['currentPage']
        ..limit = json['limit']
        ..totalPages = json['totalPages']
        ..totalItems = json['totalItems']
        ..hasNextPage = parseNullableBool(json['hasNextPage'])
        ..hasPrevPage = parseNullableBool(json['hasPrevPage'])
        ..nextPage = json['nextPage'];
}

class Summary {
  String? managerEmail;
  num? totalSales;
  List<String>? salesIds;
  String? dataType;
  FiltersApplied? filtersApplied;

  Summary();

  factory Summary.fromJson(Map<String, dynamic> json) =>
      Summary()
        ..managerEmail = json['managerEmail']
        ..totalSales = json['totalSales']
        ..salesIds =
            json['salesIds'] != null
                ? List<String>.from(json['salesIds'])
                : null
        ..dataType = json['dataType']
        ..filtersApplied =
            json['filtersApplied'] != null
                ? FiltersApplied.fromJson(json['filtersApplied'])
                : null;
}

class FiltersApplied {
  bool? sales;
  bool? stage;
  bool? project;
  bool? developer;
  bool? channel;
  bool? campaign;
  String? leadisactive;
  String? keyword;

  String? createdFrom;
  String? createdTo;
  String? stageDateFrom;
  String? stageDateTo;

  FiltersApplied();

  factory FiltersApplied.fromJson(Map<String, dynamic> json) =>
      FiltersApplied()
        ..sales = json['sales']
        ..stage = json['stage']
        ..project = json['project']
        ..developer = json['developer']
        ..channel = json['channel']
        ..campaign = json['campaign']
        ..createdFrom = json['createdFrom']
        ..createdTo = json['createdTo']
        ..stageDateFrom = json['stageDateFrom']
        ..stageDateTo = json['stageDateTo']
        ..leadisactive = json['leadisactive']
        ..keyword = json['keyword'];
}

class Stage {
  String? id;
  String? name;
  StageType? stagetype;

  Stage();

  factory Stage.fromJson(Map<String, dynamic> json) =>
      Stage()
        ..id = json['_id']
        ..name = json['name']
        ..stagetype =
            json['stagetype'] != null
                ? StageType.fromJson(json['stagetype'])
                : null;
}

class StageType {
  String? id;
  String? name;

  StageType();

  factory StageType.fromJson(Map<String, dynamic> json) =>
      StageType()
        ..id = json['_id']
        ..name = json['name'];
}
