import 'package:gpsf_app/core/widgets/pdf_icon.dart';
import 'package:gpsf_app/core/status_colors.dart';
import '../../shared/issues/widgets/issue_agency_logo.dart';
import '../../../core/widgets/editor_content.dart';
import '../../../core/text/html_text.dart';
import '../../shared/meetings/data/meeting_request.dart';
import '../../shared/issues/data/working_group_issue.dart';
import '../../shared/issues/widgets/issue_display.dart';
import '../../../translations/app_localizations.dart';
import 'package:flutter/material.dart';

import '../../../core/app_colors.dart';
import '../../../core/widgets/pdf_attachment_preview.dart';

class MeetingRequestDetailScreen extends StatefulWidget {
  const MeetingRequestDetailScreen({
    super.key,
    required this.title,
    this.request,
    this.translationPage = 'meeting_requests',
  });

  final MeetingRequest? request;
  final String translationPage;
  final String title;

  @override
  State<MeetingRequestDetailScreen> createState() =>
      _MeetingRequestDetailScreenState();
}

class _MeetingRequestDetailScreenState
    extends State<MeetingRequestDetailScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) => TranslationPageScope(
    page: widget.translationPage,
    child: Builder(builder: _buildContent),
  );

  Widget _buildContent(BuildContext context) {
    final language = AppLocalizations.of(context).language;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? AppColors.darkBackground : Colors.white;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colors.onSurface, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          AppLocalizations.of(context).text('meetingRequestDetails'),
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.more_horiz, color: colors.onSurface, size: 22),
            onPressed: () {},
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border(context)),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  Text(
                    widget.request?.displayTitle(language) ?? widget.title,
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 15,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _PrivateSectorInfoGrid(request: widget.request),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _PersonChip(
                          label: AppLocalizations.of(
                            context,
                          ).text('submittedBy'),
                          name: widget.request?.submittedBy ?? 'Sabada',
                        ),
                        if (widget.request?.receivedBy.isNotEmpty == true) ...[
                          const SizedBox(width: 10),
                          _PersonChip(
                            label: AppLocalizations.of(
                              context,
                            ).text('receivedBy'),
                            name: widget.request!.receivedBy,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _DetailTabs(
                    selectedIndex: _selectedTab,
                    onSelected: (index) => setState(() => _selectedTab = index),
                  ),
                  const SizedBox(height: 16),
                  switch (_selectedTab) {
                    0 => _DescriptionsView(
                      description: widget.request?.displayDescriptionHtml(
                        language,
                      ),
                    ),
                    _ => _AllIssuesView(issues: widget.request?.issues),
                  },
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivateSectorInfoGrid extends StatelessWidget {
  const _PrivateSectorInfoGrid({this.request});
  final MeetingRequest? request;

  @override
  Widget build(BuildContext context) {
    final agencies =
        request?.displayAgencies(AppLocalizations.of(context).language) ??
        'MAFF';
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _DetailInfoBlock(
                label: AppLocalizations.of(context).text('submittedDate'),
                value: request == null
                    ? 'Aug 10, 2025'
                    : issueDate(context, request!.submittedAt),
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _DetailInfoBlock(
                label: AppLocalizations.of(context).text('status'),
                value: meetingRequestStatusLabel(
                  context,
                  request?.status ?? 'SUBMITTED',
                ),
                valueColor: Color(0xFF16A34A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).text('governmentAgency'),
                    style: TextStyle(
                      color: AppColors.mutedText,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      IssueAgencyLogo(
                        path: request?.agencyLogo ?? '',
                        size: 14,
                        iconSize: 9,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          agencies.isEmpty ? '—' : agencies,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _PdfBlock(
                label: AppLocalizations.of(
                  context,
                ).text('meetingRequestDocument'),
                request: request,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailInfoBlock extends StatelessWidget {
  const _DetailInfoBlock({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Theme.of(context).colorScheme.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _PdfBlock extends StatelessWidget {
  const _PdfBlock({required this.label, this.request});
  final MeetingRequest? request;

  final String label;

  @override
  Widget build(BuildContext context) {
    final path = request?.letterPath ?? '';
    return PdfAttachmentPreview(
      path: path,
      name: pdfAttachmentName(path, name: request?.letterName),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const PdfIcon(size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pdfAttachmentName(path, name: request?.letterName),
                      style: TextStyle(
                        color: AppColors.primaryText(context),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      request == null
                          ? '—'
                          : (request!.letterSize == null
                                ? '—'
                                : '${AppLocalizations.of(context).number(request!.letterSize! / 1024, decimalPlaces: 0)} KB'),
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 7,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PersonChip extends StatelessWidget {
  const _PersonChip({required this.label, required this.name});

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: 31,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE4E7EC),
        ),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label : ',
              style: const TextStyle(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w500,
              ),
            ),
            TextSpan(
              text: name,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}

class _DetailTabs extends StatelessWidget {
  const _DetailTabs({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = [l10n.text('descriptions'), l10n.text('allIssues')];

    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border(context))),
      ),
      child: Row(
        children: List.generate(
          labels.length,
          (index) => Expanded(
            child: InkWell(
              onTap: () => onSelected(index),
              child: Container(
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selectedIndex == index
                          ? AppColors.accent(context)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  labels[index],
                  style: TextStyle(
                    color: selectedIndex == index
                        ? AppColors.accent(context)
                        : AppColors.mutedText,
                    fontSize: 13,
                    fontWeight: selectedIndex == index
                        ? FontWeight.w700
                        : FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DescriptionsView extends StatelessWidget {
  const _DescriptionsView({this.description});
  final String? description;

  @override
  Widget build(BuildContext context) {
    return EditorContent(
      description ??
          'ខ្ញុំសូមស្នើឱ្យរៀបចំប្រជុំពិសេសមួយដើម្បីដោះស្រាយនិងឆ្លើយតបចំពោះបញ្ហាប្រឈមមធ្យមចំនួន ៥ ដែលកំពុងមានឥទ្ធិពលលើការងាររបស់យើង។ គោលបំណងនៃប្រជុំនេះគឺដើម្បីប្រមូលផ្តុំអ្នកពាក់ព័ន្ធទាំងអស់ រួមទាំងសមាជិកក្រុម និងអ្នកធ្វើសេចក្តីសម្រេច នៅក្នុងបរិយាកាសសហការដែលអាចពិភាក្សាភ្នាប់បញ្ហាទាំងអស់ បញ្ហាមូលហេតុដើម ស្វែងរកដំណោះស្រាយរួម និងកំណត់ផែនការអនុវត្តជាក់ស្តែង។ ប្រជុំនេះនឹងត្រូវរៀបចំជាផ្នែក ៥ ដោយផ្នែកនីមួយៗផ្តោតលើបញ្ហាប្រឈមមធ្យមមួយៗ។ ក្នុងផ្នែកនីមួយៗយើងនឹង៖\n'
              '  1. បង្ហាញសេចក្តីសង្ខេបអំពីបញ្ហាប្រឈម រួមទាំងទិន្នន័យ ឬឧទាហរណ៍ដែលបង្ហាញពីបញ្ហា។\n'
              '  2. វិភាគមូលហេតុ និងកត្តាដែលបណ្តាល។\n'
              '  3. ពិភាក្សាអំពីដំណោះស្រាយសក្តិសម ពិនិត្យលទ្ធភាព ហានិភ័យ និងអត្ថប្រយោជន៍។\n'
              '  4. សម្រេចយុទ្ធសាស្ត្រជាក់លាក់ ដោយកំណត់អ្នកទទួលខុសត្រូវ និងកាលកំណត់។\n\n'
              'លទ្ធផលដែលរំពឹងទុកពីប្រជុំនេះ៖\n'
              'គឺការទទួលបានឯកសារយុទ្ធការអំពើដោះស្រាយ និងផែនការតាមដាន ដើម្បីធានាថាការអនុវត្តមានប្រសិទ្ធភាព។ ការងាររួមគ្នានៅក្នុងប្រជុំពិសេស និងផ្តោតលើដំណោះស្រាយនេះ នឹងជួយបង្កើនការសហការរវាងក្រុម ធ្វើឱ្យការអនុវត្តមានប្រសិទ្ធភាព និងលុបបំបាត់ឧបសគ្គដែលរារាំងការរីកចម្រើន។\n'
              'ប្រជុំនេះមានសារៈសំខាន់ ដើម្បីធានាថាការងាររបស់យើងស្របគ្នា ការងារកំពុងដំណើរការមានភាពរលូន និងដោះស្រាយបញ្ហាប្រឈមទាំងនេះមុ...',
      style: TextStyle(
        color: AppColors.secondaryText(context),
        fontSize: 12,
        height: 1.6,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _AllIssuesView extends StatelessWidget {
  const _AllIssuesView({this.issues});
  final List<WorkingGroupIssue>? issues;

  @override
  Widget build(BuildContext context) {
    if (issues != null) {
      if (issues!.isEmpty) {
        return Text(AppLocalizations.of(context).text('noIssuesFound'));
      }
      return Column(
        children: [
          for (final issue in issues!)
            _IssueCard(
              title: issue.localizedText(
                'title',
                AppLocalizations.of(context).language,
              ),
              category: issue.localizedText(
                'category',
                AppLocalizations.of(context).language,
              ),
              status: issueStatusLabel(context, issue),
              issue: issue,
            ),
        ],
      );
    }
    return Column(
      children: const [
        _IssueCard(
          title: 'Joint Inspection',
          category: 'Procedure',
          status: 'Solved',
        ),
        _IssueCard(
          title: 'Climate Issue',
          category: 'Governance',
          status: 'Not Addressed',
        ),
      ],
    );
  }
}

class _IssueCard extends StatelessWidget {
  const _IssueCard({
    required this.title,
    required this.category,
    required this.status,
    this.issue,
  });

  final WorkingGroupIssue? issue;
  final String title;
  final String category;
  final String status;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final statusColor = StatusColors.workflow(
      context,
      issue?.statusCode ?? status,
    );
    final statusBg = statusColor.withValues(alpha: .08);
    final statusBorder = statusColor.withValues(alpha: .3);

    return InkWell(
      onTap: () {
        _showIssueDetailsSheet(
          context,
          title: title,
          category: category,
          status: status,
          issue: issue,
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : const Color(0xFFFAFAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : const Color(0xFFEAEAEA),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: statusBorder),
                  ),
                  child: Text(
                    AppLocalizations.of(context).status(status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              AppLocalizations.of(context).category(category),
              style: const TextStyle(
                color: Color(0xFF7C3AED),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              issue == null
                  ? 'The private sector stated that cultivation is largely dependent on the weather (rain), and the private sector also observed that the Ministry of Water Resources and...'
                  : htmlToPlainText(
                      issue!.localizedText(
                        'description',
                        AppLocalizations.of(context).language,
                      ),
                    ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.secondaryText(context),
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _showIssueDetailsSheet(
  BuildContext context, {
  required String title,
  required String category,
  required String status,
  WorkingGroupIssue? issue,
}) {
  final page = TranslationPageScope.maybeOf(context) ?? 'meeting_requests';
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => TranslationPageScope(
      page: page,
      child: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context);
          final language = l10n.language;
          final primaryAgency = issue?.displayAgencyByOrder(1, language) ?? '';
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final background = isDark ? AppColors.darkCard : Colors.white;

          return Container(
            decoration: BoxDecoration(
              color: background,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkBorder
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      AppLocalizations.of(context).text('issuesDetails'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    issue?.localizedText('title', language) ?? title,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 15,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(
                                context,
                              ).text('governmentAgency'),
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: 4),
                            Row(
                              children: [
                                if (primaryAgency.isNotEmpty) ...[
                                  IssueAgencyLogo(
                                    path: issue?.agencyLogosByOrder[1] ?? '',
                                    size: 22,
                                    iconSize: 14,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Expanded(
                                  child: Text(
                                    primaryAgency.isEmpty ? '—' : primaryAgency,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context).text('status'),
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '• ${issue == null ? l10n.status(status) : issueStatusLabel(context, issue)}',
                              style: TextStyle(
                                color: StatusColors.workflow(
                                  context,
                                  issue?.statusCode ?? status,
                                ),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(context).text('categories'),
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.category(
                                issue?.localizedText('category', language) ??
                                    category,
                              ),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppLocalizations.of(
                                context,
                              ).text('issueDocument'),
                              style: TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            PdfAttachmentPreview(
                              path: issue?.attachmentPath ?? '',
                              name: pdfAttachmentName(
                                issue?.attachmentPath ?? '',
                                name: issue?.attachmentName,
                              ),
                              child: Row(
                                children: [
                                  const PdfIcon(size: 16),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      pdfAttachmentName(
                                        issue?.attachmentPath ?? '',
                                        name: issue?.attachmentName,
                                      ),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkBackground
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      '${AppLocalizations.of(context).text('submittedBy')} : ',
                                  style: TextStyle(color: AppColors.mutedText),
                                ),
                                TextSpan(
                                  text: AppLocalizations.of(context)
                                      .workingGroup(
                                        issue?.localizedText(
                                              'submittedBy',
                                              language,
                                            ) ??
                                            'Sabada',
                                      ),
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkBackground
                                : const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text:
                                      '${AppLocalizations.of(context).text('submittedDate')} : ',
                                  style: TextStyle(color: AppColors.mutedText),
                                ),
                                TextSpan(
                                  text: issue == null
                                      ? 'Jun 24 2025'
                                      : issueDate(context, issue.createdAt),
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        if (issue != null) ...[
                          for (final order in [2, 3, 4, 5])
                            Container(
                              margin: const EdgeInsets.only(left: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.fieldBackground(context),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: AppColors.border(
                                    context,
                                  ).withValues(alpha: 0.5),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${AppLocalizations.of(context).text(switch (order) {
                                      2 => 'governmentSecondAgency',
                                      3 => 'governmentThirdAgency',
                                      4 => 'governmentFourthAgency',
                                      _ => 'governmentFifthAgency',
                                    })} : ',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.mutedText,
                                    ),
                                  ),
                                  if (issue
                                      .displayAgencyByOrder(order, language)
                                      .isNotEmpty) ...[
                                    IssueAgencyLogo(
                                      path:
                                          issue.agencyLogosByOrder[order] ?? '',
                                      size: 18,
                                      iconSize: 12,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Text(
                                    issue
                                            .displayAgencyByOrder(
                                              order,
                                              language,
                                            )
                                            .isEmpty
                                        ? '—'
                                        : issue.displayAgencyByOrder(
                                            order,
                                            language,
                                          ),
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    AppLocalizations.of(context).text('issuesDescriptions'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  if (issue != null)
                    EditorContent(
                      issue.localizedText('description', language),
                      style: TextStyle(
                        color: AppColors.secondaryText(context),
                        fontSize: 12,
                        height: 1.5,
                      ),
                    )
                  else
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: AppColors.secondaryText(context),
                          fontSize: 12,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text:
                                issue?.description ??
                                'សូមស្នើឡើងរៀបចំប្រជុំពិសេសមួយដើម្បីដោះស្រាយនិងឆ្លើយតបចំពោះបញ្ហាប្រឈមមធ្យមចំនួន ៥ ដែលកំពុងមានឥទ្ធិពលលើការងាររបស់យើង។ គោលបំណងនៃប្រជុំនេះគឺដើម្បីប្រមូលផ្តុំអ្នកពាក់ព័ន្ធទាំងអស់... ',
                          ),
                          TextSpan(
                            text: issue == null
                                ? AppLocalizations.of(context).text('readMore')
                                : '',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 18),
                  Text(
                    AppLocalizations.of(context).text('recommendations'),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  if (issue != null)
                    EditorContent(
                      issue.localizedText('recommendation', language),
                      style: TextStyle(
                        color: AppColors.secondaryText(context),
                        fontSize: 12,
                        height: 1.5,
                      ),
                    )
                  else
                    RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: AppColors.secondaryText(context),
                          fontSize: 12,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          TextSpan(
                            text:
                                issue?.recommendation ??
                                'ផ្អែកលើការស្នើសុំបណ្តោះអាសន្ន៖ ភ្នាក់ងារតាមដានរដ្ឋបាលនឹងសម្របសម្រួលជាមួយ... ',
                          ),
                          TextSpan(
                            text: issue == null
                                ? AppLocalizations.of(context).text('readMore')
                                : '',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}
