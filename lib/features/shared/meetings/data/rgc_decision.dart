import '../../../../core/text/document_metadata.dart';
import '../../../../core/text/api_localized_names.dart';
import '../../../../translations/app_language.dart';
import '../../issues/data/issue_progress_report.dart';
import '../../../../core/text/html_text.dart';
import '../../../../core/widgets/filters/filter_models.dart';

class RgcDecision {
  RgcDecision(Map<String, dynamic> json)
    : id = _int(json['id']),
      plenaryId = _int(json['plenaryId'] ?? _object(json['plenary'])['id']),
      stakeholderId = _int(
        json['stakeholderId'] ?? _object(json['stakeholder'])['id'],
      ),
      plenaryName = _string(_object(json['plenary'])['name']),
      plenaryStatus = _plenaryStatus(json),
      plenaryMeetingDate = _date(_object(json['plenary'])['meetingDate']),
      workingGroups = _workingGroups(json),
      measureCategory = _string(
        json['measureCategory'] is String
            ? json['measureCategory']
            : _object(json['measureCategory'])['name'] ?? json['category'],
      ),
      decisionDate = _date(json['dateOfDecision'] ?? json['meetingDate']),
      agencyName = _string(_object(json['stakeholder'])['name']),
      agencyLogo = _string(_object(json['stakeholder'])['logo']),
      status = _string(json['status']),
      statusCode = _string(json['statusCode']),
      meetingDate = _date(json['meetingDate']),
      category = json['category'] is String
          ? _string(json['category'])
          : _string(
              _object(json['categoryInfo'])['name'] ??
                  _object(json['category'])['name'],
            ),
      focalPerson = _string(json['focalPerson']),
      _focalPersonKh = _string(json['focalPersonKh']),
      _categoryKh = _string(
        _object(json['categoryInfo'])['khName'] ??
            _object(json['category'])['khName'],
      ),
      _decisionKh = _string(json['decisionKh']),
      _verificationSourceKh = _string(json['verificationSourceKh']),
      content = htmlToPlainText(_string(json['decision'])),
      decisionHtml = _string(json['decision']),
      indicatorName = _string(
        json['indicatorName'] ?? _object(json['indicator'])['name'],
      ),
      verificationSource = _string(json['verificationSource']),
      issueTitles = List.unmodifiable(
        (json['issues'] is List ? json['issues'] as List : const [])
            .map((issue) => _string(_object(issue)['title']))
            .where((title) => title.trim().isNotEmpty),
      ),
      verificationLink = _string(json['verificationLink']),
      links = Set.unmodifiable(_links(json));

  final int id, plenaryId, stakeholderId;
  final Set<String> links;
  int get linkCount => links.length;
  final String plenaryName, plenaryStatus, measureCategory;
  final List<String> workingGroups, issueTitles;
  final DateTime? decisionDate;
  final String agencyName,
      agencyLogo,
      status,
      statusCode,
      category,
      focalPerson,
      content,
      decisionHtml,
      indicatorName,
      verificationSource,
      verificationLink;
  final DateTime? meetingDate, plenaryMeetingDate;
  final String _decisionKh, _categoryKh, _focalPersonKh, _verificationSourceKh;
  String decisionFor(AppLanguage language) =>
      apiLocalizedText(decisionHtml, _decisionKh, language);
  String contentFor(AppLanguage language) =>
      htmlToPlainText(decisionFor(language));
  String categoryFor(AppLanguage language) =>
      apiLocalizedText(category, _categoryKh, language);
  String focalPersonFor(AppLanguage language) =>
      apiLocalizedText(focalPerson, _focalPersonKh, language);
  String verificationSourceFor(AppLanguage language) =>
      apiLocalizedText(verificationSource, _verificationSourceKh, language);
  Map<String, Iterable<String>> get filterValues => {
    'local.workingGroup': workingGroups,
    'local.dateOfDecision': [FilterSelection.dateValue(decisionDate)],
  };

  static Map<String, dynamic> _object(Object? value) =>
      value is Map<String, dynamic> ? value : const <String, dynamic>{};

  static int _int(Object? value) => value is int ? value : 0;

  static String _string(Object? value) => value is String ? value : '';

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;

  static String _plenaryStatus(Map<String, dynamic> json) {
    final plenary = _object(json['plenary']);
    final label = _string(plenary['status']).trim();
    return label.isNotEmpty ? label : _string(plenary['statusCode']).trim();
  }

  static List<String> _workingGroups(Map<String, dynamic> json) {
    final names = <String>{};
    final direct = _string(_object(json['workingGroup'])['name']);
    if (direct.isNotEmpty) names.add(direct);
    final issues = json['issues'];
    if (issues is List) {
      for (final issue in issues) {
        final name = _string(_object(_object(issue)['stakeholder'])['name']);
        if (name.isNotEmpty) names.add(name);
      }
    }
    return List.unmodifiable(names);
  }

  static Set<String> _links(Map<String, dynamic> json) {
    final links = <String>{};
    void add(Object? value) {
      if (value is String && value.trim().isNotEmpty) links.add(value);
    }

    add(json['verificationLink']);
    final issues = json['issues'];
    if (issues is List) {
      for (final issue in issues) {
        final item = _object(issue);
        add(item['attachment']);
        add(item['escalation']);
      }
    }
    return links;
  }
}

class RgcDecisionGroup {
  RgcDecisionGroup(Iterable<RgcDecision> decisions)
    : decisions = List.unmodifiable(decisions);

  final List<RgcDecision> decisions;
  List<int> get decisionIds =>
      decisions.map((decision) => decision.id).toList();
  String get agencyName => decisions.first.agencyName;
  String get agencyLogo => decisions.first.agencyLogo;
  String get plenaryName => decisions.first.plenaryName;
  DateTime? get meetingDate => decisions
      .map((decision) => decision.plenaryMeetingDate)
      .firstWhere((date) => date != null, orElse: () => null);
  String get category => _distinct((decision) => decision.category);
  String get focalPerson => _distinct((decision) => decision.focalPerson);
  String categoryFor(AppLanguage language) =>
      _distinct((decision) => decision.categoryFor(language));
  String focalPersonFor(AppLanguage language) =>
      _distinct((decision) => decision.focalPersonFor(language));
  // A ministry/plenary group has the plenary's workflow status. Individual
  // decision and linked issue statuses remain on their respective records.
  String get status => decisions
      .map((decision) => decision.plenaryStatus)
      .firstWhere((status) => status.trim().isNotEmpty, orElse: () => '');
  int get linkCount =>
      decisions.expand((decision) => decision.links).toSet().length;

  String _distinct(String Function(RgcDecision) value) => decisions
      .map(value)
      .where((value) => value.trim().isNotEmpty)
      .toSet()
      .join(', ');

  static List<RgcDecisionGroup> fromDecisions(Iterable<RgcDecision> decisions) {
    final groups = <(int, int, int), List<RgcDecision>>{};
    final seen = <int>{};
    for (final decision in decisions) {
      if (!seen.add(decision.id)) continue;
      // Missing identities must not merge unrelated ministries or plenaries.
      final key = (
        decision.stakeholderId,
        decision.plenaryId,
        decision.stakeholderId > 0 && decision.plenaryId > 0 ? 0 : decision.id,
      );
      groups.putIfAbsent(key, () => []).add(decision);
    }
    return groups.values.map(RgcDecisionGroup.new).toList();
  }
}

class RgcMinistry {
  const RgcMinistry({required this.id, required this.name});
  final int id;
  final String name;

  factory RgcMinistry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'] ?? json['nameEn'] ?? json['nameKh'];
    if (id is! int || id <= 0 || name is! String || name.isEmpty) {
      throw const FormatException();
    }
    return RgcMinistry(id: id, name: name);
  }
}

class RgcDecisionPage {
  const RgcDecisionPage({required this.items, required this.totalPages});
  final List<RgcDecision> items;
  final int totalPages;

  factory RgcDecisionPage.fromJson(Map<String, dynamic> json) {
    final items = json['items'];
    final meta = json['meta'];
    if (items is! List || meta is! Map<String, dynamic>) {
      throw const FormatException();
    }
    final totalPages = meta['totalPages'];
    if (totalPages is! int || totalPages < 0) throw const FormatException();
    return RgcDecisionPage(
      items: List.unmodifiable(
        items.map((item) {
          if (item is! Map<String, dynamic>) throw const FormatException();
          final decision = RgcDecision(item);
          if (decision.id <= 0) throw const FormatException();
          return decision;
        }),
      ),
      totalPages: totalPages,
    );
  }
}

class RgcDecisionDetail {
  RgcDecisionDetail.fromJson(
    Map<String, dynamic> json, {
    DateTime? plenaryDeadline,
  }) : decision = RgcDecision(json),
       deadline =
           _date(json['deadline']) ??
           _date(
             json['plenary'] is Map<String, dynamic>
                 ? (json['plenary'] as Map<String, dynamic>)['deadline']
                 : null,
           ) ??
           plenaryDeadline,
       approvalReport = _string(json['approvalReport']),
       decisionContent = _string(json['decision']),
       indicatorName = _string(
         json['indicatorName'] ??
             (json['indicator'] is Map<String, dynamic>
                 ? (json['indicator'] as Map<String, dynamic>)['name']
                 : null),
       ),
       indicatorDescription = _string(
         json['indicatorDescription'] ??
             _object(json['indicator'])['description'],
       ),
       verificationSource = _string(json['verificationSource']),
       verificationLink = _string(json['verificationLink']),
       issues = List.unmodifiable(_issueList(json)),
       ministryName =
           _string(
             _object(json['stakeholder'])['description'],
           ).trim().isNotEmpty
           ? _string(_object(json['stakeholder'])['description'])
           : _string(_object(json['stakeholder'])['name']),
       workflowStatus = _workflowStatus(json),
       progressReports = List.unmodifiable(
         (json['progressReports'] is List
                 ? json['progressReports'] as List
                 : const [])
             .whereType<Map<String, dynamic>>()
             .map(RgcDecisionProgressReport.fromJson),
       );

  final RgcDecision decision;
  final DateTime? deadline;
  final String approvalReport;
  final String decisionContent,
      indicatorName,
      indicatorDescription,
      verificationSource,
      verificationLink;
  final List<RgcDecisionIssue> issues;
  final String ministryName, workflowStatus;
  final List<RgcDecisionProgressReport> progressReports;

  static Map<String, dynamic> _object(Object? value) =>
      value is Map<String, dynamic> ? value : const {};

  static String _workflowStatus(Map<String, dynamic> json) {
    final explicit = _string(json['rgcStatus']).trim();
    if (explicit.isNotEmpty) return explicit;
    if (json['isDraft'] == true || json['saveAsDraft'] == true) return 'Draft';
    if (_string(json['submittedToCdcAt']).trim().isNotEmpty) return 'Submitted';
    return '';
  }

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
  static String _string(Object? value) => value is String ? value : '';
  static Iterable<RgcDecisionIssue> _issueList(
    Map<String, dynamic> json,
  ) sync* {
    final value = json['issues'];
    final hasDecision = [
      'rgcDecision',
      'decision',
      'rgcDecisionKh',
      'decisionKh',
    ].any((key) => json[key] is String);
    if (value is List) {
      if (value.isEmpty && hasDecision) {
        yield RgcDecisionIssue.fromJson(json);
      }
      for (final item in value) {
        if (item is Map<String, dynamic>) {
          yield RgcDecisionIssue.fromJson(item, decision: json);
        }
      }
    } else if (hasDecision) {
      yield RgcDecisionIssue.fromJson(json);
    }
  }
}

class RgcDecisionProgressReport {
  RgcDecisionProgressReport.fromJson(Map<String, dynamic> json)
    : report = IssueProgressReport.fromJson(json),
      status = json['status'] is String
          ? json['status'] as String
          : json['issueStatus'] is Map
          ? (json['issueStatus'] as Map)['name'] as String? ?? ''
          : '';

  final IssueProgressReport report;
  final String status;
}

class RgcDecisionIssue {
  RgcDecisionIssue.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? decision,
  }) : title = _string(json['title']),
       status = _string(
         _object(json['issueStatus'])['name'] ??
             json['status'] ??
             decision?['status'],
       ),
       submittedBy = _string(
         _object(json['stakeholder'])['name'] ?? json['submittedBy'],
       ),
       submittedByName = _string(
         json['submittedByName'] ??
             _nonEmpty(_object(json['user'])['name']) ??
             _nonEmpty(json['submittedBy']) ??
             _object(json['stakeholder'])['name'],
       ),
       submittedDate = _date(
         json['submittedDate'] ??
             json['createdAt'] ??
             decision?['submittedToCdcAt'],
       ),
       governmentAgencies = _agencies(json),
       meetingRequestId = _int(_object(json['meetingRequest'])['id']),
       meetingRequestDocumentPath = _documentPath(json),
       meetingRequestDocumentName = _documentName(json),
       meetingDate = _meetingDate(json) ?? _date(decision?['meetingDate']),
       category = _string(
         _object(json['category'])['name'] ??
             json['category'] ??
             decision?['category'],
       ),
       focalPerson = _string(json['focalPerson'] ?? decision?['focalPerson']),
       description = _plainText(
         json['description'] ?? json['issuesDescription'],
       ),
       recommendations = _plainText(
         json['recommendations'] ?? json['recommendation'],
       ),
       rgcDecision = _plainText(
         json['rgcDecision'] ?? json['decision'] ?? decision?['decision'],
       ),
       indicators = _plainText(
         json['indicators'] ??
             _report(decision)['indicators'] ??
             _nonEmpty(decision?['indicatorDescription']) ??
             decision?['indicatorName'],
       ),
       progressSolution = _plainText(
         json['progressSolution'] ?? _report(decision)['progressSolution'],
       ),
       implementationChallenges = _plainText(
         json['implementationChallenges'] ??
             _report(decision)['implementationChallenges'],
       ),
       request = _plainText(json['request'] ?? _report(decision)['requests']),
       nextStep = _plainText(json['nextStep']),
       richText = _richText(json, decision),
       _decisionKh = _string(
         json['rgcDecisionKh'] ??
             json['decisionKh'] ??
             (json['rgcDecision'] == null && json['decision'] == null
                 ? _object(decision)['decisionKh']
                 : null),
       ),
       _verificationSourceKh = _string(
         json['sourceOfVerificationKh'] ??
             json['verificationSourceKh'] ??
             (json['sourceOfVerification'] == null
                 ? _report(decision)['sourceOfVerificationKh'] ??
                       (_report(decision)['sourceOfVerification'] == null
                           ? _object(decision)['verificationSourceKh']
                           : null)
                 : null),
       ),
       _categoryKh = _string(
         _object(json['category'])['khName'] ??
             _object(json['categoryInfo'])['khName'] ??
             (json['category'] == null
                 ? _object(decision?['categoryInfo'])['khName']
                 : null),
       ),
       sourceOfVerification = _plainText(
         json['sourceOfVerification'] ??
             json['verificationSource'] ??
             _report(decision)['sourceOfVerification'] ??
             decision?['verificationSource'],
       ),
       verificationLink = _string(
         json['verificationLink'] ??
             _report(decision)['linkToVerificationSource'] ??
             decision?['verificationLink'],
       );

  final String title,
      status,
      submittedBy,
      submittedByName,
      category,
      focalPerson,
      description;
  final String recommendations, rgcDecision, indicators, progressSolution;
  final String implementationChallenges, request, nextStep;
  final String sourceOfVerification, verificationLink;
  final String _decisionKh, _verificationSourceKh, _categoryKh;
  String categoryFor(AppLanguage language) =>
      apiLocalizedText(category, _categoryKh, language);
  String richTextFor(
    String field,
    AppLanguage language, {
    String fallback = '',
  }) => apiLocalizedText(richText[field] ?? fallback, switch (field) {
    'rgcDecision' => _decisionKh,
    'sourceOfVerification' => _verificationSourceKh,
    _ => null,
  }, language);
  final Map<String, String> richText;
  final Map<int, String> governmentAgencies;
  final int meetingRequestId;
  final String meetingRequestDocumentPath, meetingRequestDocumentName;
  final DateTime? submittedDate, meetingDate;

  static Object? _nonEmpty(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static Map<String, dynamic> _report(Map<String, dynamic>? decision) {
    final reports = decision?['progressReports'];
    return reports is List && reports.isNotEmpty
        ? _object(reports.last)
        : const {};
  }

  static Map<int, String> _agencies(Map<String, dynamic> json) {
    final agencies = json['governmentAgencies'];
    return Map.unmodifiable({
      if (agencies is List)
        for (final agency in agencies)
          if (_int(_object(agency)['agencyOrder']) > 0)
            _int(_object(agency)['agencyOrder']): _string(
              _object(_object(agency)['stakeholder'])['name'],
            ),
    });
  }

  static DateTime? _date(Object? value) =>
      value is String ? DateTime.tryParse(value) : null;
  static String _string(Object? value) => value is String ? value : '';
  static int _int(Object? value) => value is int ? value : 0;
  static Map<String, dynamic> _object(Object? value) =>
      value is Map<String, dynamic> ? value : const {};
  static Object? _meetingDocument(Map<String, dynamic> json) {
    final request = _object(json['meetingRequest']);
    final meetings = request['meetings'];
    final attachment = json['attachment'];
    if (attachment is String && attachment.trim().isNotEmpty) {
      return attachment;
    }
    if (_string(_object(attachment)['path']).trim().isNotEmpty) {
      return attachment;
    }
    return request['meetingRequestLetter'] ??
        request['documentReference'] ??
        (meetings is List && meetings.isNotEmpty
            ? _object(meetings.first)['documentReference']
            : null);
  }

  static String _documentPath(Map<String, dynamic> json) {
    final document = _meetingDocument(json);
    return document is String ? document : _string(_object(document)['path']);
  }

  static String _documentName(Map<String, dynamic> json) {
    final document = _object(_meetingDocument(json));
    return documentOriginalName(document);
  }

  static DateTime? _meetingDate(Map<String, dynamic> json) {
    final meetings = _object(json['meetingRequest'])['meetings'];
    if (meetings is List && meetings.isNotEmpty) {
      return _date(_object(meetings.first)['meetingDate']);
    }
    return _date(json['meetingDate']);
  }

  static String _plainText(Object? value) {
    return htmlToPlainText(_string(value));
  }

  static Map<String, String> _richText(
    Map<String, dynamic> json,
    Map<String, dynamic>? decision,
  ) => Map.unmodifiable({
    'issuesDescription': _string(
      json['description'] ?? json['issuesDescription'],
    ),
    'recommendations': _string(
      json['recommendations'] ?? json['recommendation'],
    ),
    'rgcDecision': _string(
      json['rgcDecision'] ?? json['decision'] ?? decision?['decision'],
    ),
    'indicators': _string(
      json['indicators'] ??
          _report(decision)['indicators'] ??
          _nonEmpty(decision?['indicatorDescription']) ??
          decision?['indicatorName'],
    ),
    'progressSolution': _string(
      json['progressSolution'] ?? _report(decision)['progressSolution'],
    ),
    'implementationChallenges': _string(
      json['implementationChallenges'] ??
          _report(decision)['implementationChallenges'],
    ),
    'request': _string(json['request'] ?? _report(decision)['requests']),
    'nextStep': _string(json['nextStep']),
    'sourceOfVerification': _string(
      json['sourceOfVerification'] ??
          json['verificationSource'] ??
          _report(decision)['sourceOfVerification'] ??
          decision?['verificationSource'],
    ),
  });
}

class RgcDecisionScorecard {
  const RgcDecisionScorecard({
    required this.total,
    required this.solved,
    required this.inProgress,
    required this.notAddressed,
  });

  final int total;
  final int solved;
  final int inProgress;
  final int notAddressed;

  factory RgcDecisionScorecard.fromJson(Map<String, dynamic> json) {
    final total = _count(json['total']);
    final statuses = json['byStatus'];
    if (statuses is! List) throw const FormatException();

    var solved = 0;
    var inProgress = 0;
    var notAddressed = 0;
    for (final value in statuses) {
      if (value is! Map<String, dynamic>) throw const FormatException();
      final status = value['status'];
      final count = _count(value['count']);
      if (status == 'Solved') {
        solved = count;
      } else if (status == 'In Progress') {
        inProgress = count;
      } else if (status == 'Not Addressed') {
        notAddressed = count;
      }
    }
    return RgcDecisionScorecard(
      total: total,
      solved: solved,
      inProgress: inProgress,
      notAddressed: notAddressed,
    );
  }

  static int _count(Object? value) =>
      value is int && value >= 0 ? value : (throw const FormatException());
}
