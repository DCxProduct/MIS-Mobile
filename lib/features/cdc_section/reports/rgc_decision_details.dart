import 'package:gpsf_app/core/widgets/pdf_icon.dart';
import 'package:gpsf_app/core/status_colors.dart';
import '../../../core/formatters/date_formatter.dart';
import '../../../core/text/html_text.dart';
import '../../../translations/app_language.dart';
import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_settings.dart';
import '../../../core/config/module_config.dart';
import '../../line_ministry/reports/ministry_rgc_decision_sheet.dart';
import '../../../core/widgets/editor_content.dart';
import '../../../core/widgets/pdf_attachment_preview.dart';
import '../../shared/meetings/data/meeting_request.dart';
import '../../shared/meetings/data/rgc_decision.dart';
import '../../../translations/app_localizations.dart';
import '../issues/detail_widgets.dart';

Color cdcReportBackground(BuildContext context) => AppColors.isDark(context)
    ? AppColors.darkBackground
    : const Color(0xFFF8F9FA);

BoxDecoration cdcReportCardDecoration(BuildContext context) => BoxDecoration(
  color: AppColors.cardBackground(context),
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: AppColors.border(context)),
);

String rgcDate(DateTime? date, {BuildContext? context}) {
  final displayDate = date?.isUtc == true
      ? date!.add(const Duration(hours: 7))
      : date;
  return context == null
      ? formatDate(displayDate, language: AppLanguage.english)
      : AppLocalizations.of(context).date(displayDate);
}

String plenaryDate(DateTime? date, {BuildContext? context}) => context == null
    ? formatDate(date, language: AppLanguage.english)
    : AppLocalizations.of(context).date(date);
String rgcValue(String value) => value.trim().isEmpty ? '—' : value;

class CdcRgcStatus extends StatelessWidget {
  const CdcRgcStatus({
    super.key,
    required this.status,
    this.fullWidth = false,
    this.isList = false,
  });
  final String status;
  final bool fullWidth;
  final bool isList;

  @override
  Widget build(BuildContext context) {
    final color = isList
        ? StatusColors.workflow(context, status)
        : StatusColors.rgcDecisionChip(context, status);
    return Container(
      width: fullWidth ? double.infinity : null,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .04),
        border: Border.all(color: color.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (!fullWidth) ...[
            Icon(Icons.circle_outlined, size: 10, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            AppLocalizations.of(context).status(rgcValue(status)),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: color),
          ),
        ],
      ),
    );
  }
}

AppBar _appBar(BuildContext context, {bool ministry = false}) => AppBar(
  backgroundColor: AppColors.cardBackground(context),
  surfaceTintColor: Colors.transparent,
  elevation: 0,
  centerTitle: true,
  title: Text(
    AppLocalizations.of(
      context,
    ).text(ministry ? 'meetingRequestDetails' : 'rgcDecisionDetails'),
    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
  ),
);

class CdcRgcDecisionOverviewScreen extends StatefulWidget {
  const CdcRgcDecisionOverviewScreen({
    super.key,
    required this.decisionId,
    this.additionalDecisionIds = const [],
  });
  final int decisionId;
  final List<int> additionalDecisionIds;
  @override
  State<CdcRgcDecisionOverviewScreen> createState() => _OverviewState();
}

class _OverviewState extends State<CdcRgcDecisionOverviewScreen> {
  Future<List<RgcDecisionDetail>>? _detail;

  Future<List<RgcDecisionDetail>> _loadDetails() {
    final repository = AppSettings.of(context).rgcDecisions;
    final ids = {widget.decisionId, ...widget.additionalDecisionIds};
    return Future.wait(
      ids.map((id) => repository.getDecision(id, includePlenaryDetails: true)),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _detail ??= _loadDetails();
  }

  @override
  Widget build(BuildContext context) {
    final module = AppSettings.of(context).moduleType;
    if (module != AppModuleType.lineMinistry &&
        module != AppModuleType.cdcSecretariat) {
      return _buildContent(context);
    }
    return TranslationPageScope(
      page: module == AppModuleType.cdcSecretariat
          ? 'cdc_rgc_detail'
          : 'plenary_rgc_decisions',
      child: Builder(builder: _buildContent),
    );
  }

  Widget _buildContent(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: cdcReportBackground(context),
      appBar: _appBar(
        context,
        ministry:
            AppSettings.of(context).moduleType == AppModuleType.lineMinistry,
      ),
      body: FutureBuilder<List<RgcDecisionDetail>>(
        future: _detail,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.text('rgcDecisionsLoadError')),
                    TextButton(
                      onPressed: () => setState(() {
                        _detail = _loadDetails();
                      }),
                      child: Text(l10n.text('retry')),
                    ),
                  ],
                ),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          final details = snapshot.data!;
          final detail = details.first;
          final decision = RgcDecisionGroup(
            details.map((detail) => detail.decision),
          );
          return ListView(
            key: const ValueKey('cdc-rgc-overview'),
            children: [
              Container(
                color: AppColors.cardBackground(context),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: CdcDetailInfoValue(
                            label: l10n.text('deadline'),
                            value: rgcDate(detail.deadline, context: context),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: CdcDetailInfoValue(
                            label: l10n.text('meetingDate'),
                            value: plenaryDate(
                              decision.meetingDate,
                              context: context,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: CdcDetailInfoValue(
                            label: l10n.text('numberOfRgcDecision'),
                            value: AppLocalizations.of(
                              context,
                            ).number(details.length),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: CdcDetailInfoValue(
                            label: l10n.text('status'),
                            value: AppLocalizations.of(
                              context,
                            ).status(rgcValue(decision.status)),
                            color: StatusColors.workflow(
                              context,
                              decision.status,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (detail.approvalReport.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      Text(
                        l10n.text('approvalReport'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const PdfIcon(size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              detail.approvalReport,
                              style: const TextStyle(fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 24),
                child: details.every((detail) => detail.issues.isEmpty)
                    ? Center(child: Text(l10n.text('noRgcDecisions')))
                    : Column(
                        children: [
                          for (final detail in details)
                            for (final issue in detail.issues) ...[
                              _DecisionIssueCard(detail: detail, issue: issue),
                              const SizedBox(height: 14),
                            ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DecisionIssueCard extends StatelessWidget {
  const _DecisionIssueCard({required this.detail, required this.issue});
  final RgcDecisionDetail detail;
  final RgcDecisionIssue issue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: AppColors.cardBackground(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.border(context)),
      ),
      child: InkWell(
        onTap: () {
          if (AppSettings.of(context).moduleType ==
              AppModuleType.lineMinistry) {
            showMinistryRgcDecisionSheet(
              context,
              decisionId: detail.decision.id,
              detail: detail,
            );
          } else {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CdcRgcDecisionIssueScreen(detail: detail, issue: issue),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 12,
                    child: _Info(
                      icon: Icons.calendar_month_outlined,
                      color: const Color(0xFF1890FF),
                      label: l10n.text('meetingDate'),
                      value: rgcDate(
                        detail.decision.meetingDate,
                        context: context,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 10,
                    child: _Info(
                      icon: Icons.file_copy_outlined,
                      color: const Color(0xFFB437FF),
                      label: l10n.text('categories'),
                      value: rgcValue(
                        l10n.category(
                          detail.decision.categoryFor(l10n.language),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 10,
                    child: _Info(
                      icon: Icons.person_outline,
                      color: AppColors.primaryText(context),
                      label: l10n.text('focalPerson'),
                      value: rgcValue(
                        detail.decision.focalPersonFor(l10n.language),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                rgcValue(
                  htmlToPlainText(
                    issue.richTextFor('rgcDecision', l10n.language),
                  ),
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, height: 1.35),
              ),
              const SizedBox(height: 14),
              Divider(height: 1, color: AppColors.border(context)),
              const SizedBox(height: 14),
              CdcRgcStatus(status: detail.decision.status, fullWidth: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final Color color;
  final String label, value;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 22,
        height: 22,
        color: color.withValues(alpha: .08),
        child: Icon(icon, size: 17, color: color),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: AppColors.mutedText),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    ],
  );
}

class CdcRgcDecisionIssueScreen extends StatelessWidget {
  const CdcRgcDecisionIssueScreen({
    super.key,
    required this.detail,
    required this.issue,
  });
  final RgcDecisionDetail detail;
  final RgcDecisionIssue issue;

  @override
  Widget build(BuildContext context) {
    if (AppSettings.of(context).moduleType != AppModuleType.cdcSecretariat) {
      return _buildContent(context);
    }
    return TranslationPageScope(
      page: 'cdc_rgc_detail',
      child: Builder(builder: _buildContent),
    );
  }

  Widget _buildContent(BuildContext context) => Scaffold(
    backgroundColor: cdcReportBackground(context),
    appBar: _appBar(context),
    body: CdcRgcDecisionIssueDetails(detail: detail, issue: issue),
  );
}

/// The CDC detail body, also used for decisions within a progress report.
class CdcRgcDecisionIssueDetails extends StatelessWidget {
  const CdcRgcDecisionIssueDetails({
    super.key,
    required this.detail,
    required this.issue,
    this.controller,
    this.documents,
    this.additionalIssues = const [],
  });

  final RgcDecisionDetail detail;
  final RgcDecisionIssue issue;
  final ScrollController? controller;
  final Map<String, String>? documents;
  final List<RgcDecisionIssue> additionalIssues;

  @override
  Widget build(BuildContext context) {
    final issues = [issue, ...additionalIssues];
    return ListView(
      key: const ValueKey('cdc-rgc-issue-details'),
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        for (var index = 0; index < issues.length; index++) ...[
          if (issues.length > 1 && issues[index].title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                issues[index].title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          _CdcRgcDecisionIssuePanel(
            detail: detail,
            issue: issues[index],
            documents: index == 0 ? documents : null,
          ),
          if (index < issues.length - 1) const Divider(height: 32),
        ],
      ],
    );
  }
}

class _CdcRgcDecisionIssuePanel extends StatefulWidget {
  const _CdcRgcDecisionIssuePanel({
    required this.detail,
    required this.issue,
    this.documents,
  });
  final RgcDecisionDetail detail;
  final RgcDecisionIssue issue;
  final Map<String, String>? documents;

  @override
  State<_CdcRgcDecisionIssuePanel> createState() => _IssueDetailsState();
}

class _IssueDetailsState extends State<_CdcRgcDecisionIssuePanel> {
  Future<MeetingRequest?>? _meetingRequest;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.documents == null &&
        _meetingRequest == null &&
        widget.issue.meetingRequestDocumentPath.isEmpty &&
        widget.issue.meetingRequestId > 0) {
      _meetingRequest = _loadMeetingRequest();
    }
  }

  Future<MeetingRequest?> _loadMeetingRequest() async {
    try {
      final requests = await AppSettings.of(
        context,
      ).meetingRequests.getRequests();
      for (final request in requests) {
        if (request.id == widget.issue.meetingRequestId) return request;
      }
    } catch (_) {
      // A missing or restricted request must not block the decision detail.
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final issue = widget.issue;
    final detail = widget.detail;
    final sections = [
      ('issuesDescription', issue.description),
      ('recommendations', issue.recommendations),
      ('rgcDecision', issue.rgcDecision),
      ('indicators', issue.indicators),
      ('progressSolution', issue.progressSolution),
      ('implementationChallenges', issue.implementationChallenges),
      ('request', issue.request),
      ('nextStep', issue.nextStep),
      ('sourceOfVerification', issue.sourceOfVerification),
      ('linkToVerificationSource', issue.verificationLink),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CdcDetailInfoValue(
                label: l10n.text('submittedBy'),
                value: rgcValue(l10n.workingGroup(issue.submittedBy)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CdcDetailInfoValue(
                label: l10n.text('status'),
                value: l10n.status(
                  issue.status.isEmpty ? detail.decision.status : issue.status,
                ),
                color: StatusColors.workflow(
                  context,
                  issue.status.isEmpty ? detail.decision.status : issue.status,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CdcDetailInfoValue(
                label: l10n.text('categories'),
                value: rgcValue(
                  l10n.category(
                    issue.categoryFor(l10n.language).isEmpty
                        ? detail.decision.categoryFor(l10n.language)
                        : issue.categoryFor(l10n.language),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.text('meetingRequestDocument'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FutureBuilder<MeetingRequest?>(
                    future: _meetingRequest,
                    builder: (context, snapshot) {
                      final request = snapshot.data;
                      final path = issue.meetingRequestDocumentPath.isNotEmpty
                          ? issue.meetingRequestDocumentPath
                          : request?.letterPath ?? '';
                      final name = issue.meetingRequestDocumentPath.isNotEmpty
                          ? (issue.meetingRequestDocumentName.isNotEmpty
                                ? issue.meetingRequestDocumentName
                                : pdfAttachmentName(path))
                          : request?.letterName ?? '';
                      final documents =
                          widget.documents ?? {if (path.isNotEmpty) path: name};
                      if (documents.isEmpty) {
                        return const Text('—', style: TextStyle(fontSize: 12));
                      }
                      return Column(
                        children: [
                          for (final document in documents.entries)
                            PdfAttachmentPreview(
                              path: document.key,
                              name: document.value,
                              child: Row(
                                children: [
                                  const PdfIcon(size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      document.value.isNotEmpty
                                          ? document.value
                                          : pdfAttachmentName(document.key),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              CdcDetailDateChip(
                label: l10n.text('submittedBy'),
                value: rgcValue(issue.submittedByName),
              ),
              const SizedBox(width: 20),
              CdcDetailDateChip(
                label: l10n.text('submittedDate'),
                value: rgcDate(issue.submittedDate, context: context),
              ),
              const SizedBox(width: 20),
              for (var order = 1; order <= 5; order++) ...[
                if (order > 1) const SizedBox(width: 20),
                CdcDetailDateChip(
                  label: l10n.text(
                    [
                      'governmentAgency',
                      'governmentSecondAgency',
                      'governmentThirdAgency',
                      'governmentFourthAgency',
                      'governmentFifthAgency',
                    ][order - 1],
                  ),
                  value:
                      issue.governmentAgencies[order]?.trim().isNotEmpty == true
                      ? issue.governmentAgencies[order]!
                      : l10n.text('noData'),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final section in sections) ...[
          Text(l10n.text(section.$1), style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.fieldBorder),
            ),
            child: section.$1 == 'linkToVerificationSource'
                ? SelectableText(
                    rgcValue(section.$2),
                    style: const TextStyle(
                      fontSize: 12,
                      decoration: TextDecoration.underline,
                    ),
                  )
                : EditorContent(
                    rgcValue(
                      issue.richTextFor(
                        section.$1,
                        l10n.language,
                        fallback: section.$2,
                      ),
                    ),
                    style: const TextStyle(fontSize: 12, height: 1.35),
                  ),
          ),
          const SizedBox(height: 16),
        ],
      ],
    );
  }
}
