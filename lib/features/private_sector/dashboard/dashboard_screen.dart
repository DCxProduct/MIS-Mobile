import 'dart:async';

import '../../../core/widgets/filters/api_filter_sheet.dart';
import '../../shared/dashboard/data/dashboard_repository.dart';
import '../../shared/dashboard/widgets/pswg_live_dashboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/app_colors.dart';
import '../../../core/app_settings.dart';
import '../../../core/config/module_config.dart';
import '../../../screens/account/account_screen.dart';
import '../../../translations/app_localizations.dart';
import '../../../translations/app_language.dart';
import '../../../translations/translation_sync.dart';
import '../../../widgets/app_bottom_nav_bar.dart';
import '../../../widgets/app_header.dart';

import '../../cdc_secretariat/working_group/working_group_screen.dart';
import '../../cdc_secretariat/plenary/plenary_screen.dart';
import '../../cdc_secretariat/issues/issues_screen.dart';
import '../../cdc_secretariat/profile/profile_screen.dart';
import '../../cdc_secretariat/reports/reports_screen.dart';

import '../../cdc_section/dashboard/dashboard_screen.dart';
import '../../cdc_section/issues/issues_screen.dart';
import '../../cdc_section/issues/cdc_issues_matrix_screen.dart';
import '../../cdc_section/profile/profile_screen.dart';
import '../../cdc_section/reports/reports_screen.dart';

import '../../cefp/dashboard/dashboard_screen.dart';
import '../../cefp/issues/issues_screen.dart';
import '../../cefp/issues/cdc_issues_matrix_screen.dart';
import '../../cefp/profile/profile_screen.dart';
import '../../cefp/reports/reports_screen.dart';

import '../../line_ministry/dashboard/dashboard_screen.dart';
import '../../line_ministry/issues/issues_screen.dart';
import '../../line_ministry/meetings/meeting_screen.dart';
import '../../line_ministry/profile/profile_screen.dart';
import '../../line_ministry/reports/reports_screen.dart';

import '../issues/issues_screen.dart';
import '../meetings/meeting_screen.dart';
import '../reports/reports_screen.dart';
import 'tabs/agencies_tab.dart';
import 'tabs/categories_tab.dart';
import 'tabs/plenary_categories_tab.dart';
import 'tabs/overall_tab.dart';
import 'tabs/working_group_tab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool isLoading = true;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => isLoading = false);
      }
    });
  }

  Widget _buildBodyForModule(AppModuleType moduleType, int index) {
    return switch (moduleType) {
      AppModuleType.lineMinistry => switch (index) {
        0 => const LineMinistryDashboardScreen(),
        1 => const LineMinistryMeetingScreenView(),
        2 => const LineMinistryIssuesScreenView(),
        3 => const LineMinistryReportsScreenView(),
        _ => const LineMinistryProfileScreenView(),
      },
      AppModuleType.cdcSection => switch (index) {
        0 => const CdcSectionDashboardScreenView(),
        1 => const CdcSectionIssuesMatrixScreen(),
        2 => const CdcSectionIssuesScreenView(),
        3 => const CdcSectionReportsScreenView(),
        _ => const CdcSectionProfileScreenView(),
      },
      AppModuleType.cefp => switch (index) {
        0 => const CefpDashboardScreenView(),
        1 => const CefpIssuesMatrixScreen(),
        2 => const CefpIssuesScreenView(),
        3 => const CefpReportsScreenView(),
        _ => const CefpProfileScreenView(),
      },
      AppModuleType.cdcSecretariat => switch (index) {
        5 => const DashboardPage(
          key: ValueKey('cdc-overview-dashboard'),
          initialScopeTab: 2,
          showScopeSelector: false,
        ),
        0 => const CdcWorkingGroupScreen(),
        1 => const CdcPlenaryScreen(),
        2 => const CdcSecretariatIssuesScreenView(initialTab: 1),
        3 => const CdcSecretariatReportsScreenView(),
        _ => const CdcSecretariatProfileScreenView(),
      },
      AppModuleType.privateSector => switch (index) {
        0 => const DashboardPage(),
        1 => const MeetingScreen(),
        2 => const IssuesScreen(),
        3 => const ReportScreen(),
        _ => const AccountScreen(),
      },
    };
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const DashboardLoadingScreen();
    }

    final moduleType = AppSettings.of(context).moduleType;
    final selectedIndex =
        _selectedIndex ?? (moduleType == AppModuleType.cdcSecretariat ? 5 : 0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark
        ? AppColors.darkBackground
        : const Color(0xFFF5F7FB);
    final body = _buildBodyForModule(moduleType, selectedIndex);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: background,
        systemNavigationBarIconBrightness: isDark
            ? Brightness.light
            : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: background,
        extendBody:
            !(selectedIndex == 0 &&
                (moduleType == AppModuleType.cdcSection ||
                    moduleType == AppModuleType.cefp)),
        body: body,
        bottomNavigationBar: AppBottomNavBar(
          selectedIndex: selectedIndex,
          onSelected: (index) => setState(() => _selectedIndex = index),
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    this.initialScopeTab = 2,
    this.showAppHeader = true,
    this.showScopeSelector = true,
    this.showFilterButton = true,
  });
  final int initialScopeTab;
  final bool showAppHeader;
  final bool showScopeSelector;
  final bool showFilterButton;

  @override
  State<DashboardPage> createState() => DashboardPageState();
}

class DashboardPageState extends State<DashboardPage> {
  late int _selectedScopeTab = widget.initialScopeTab;

  static const _scopes = [
    DashboardScope.plenary,
    DashboardScope.pswg,
    DashboardScope.overview,
  ];
  DashboardScope get _scope => _scopes[_selectedScopeTab];
  final _dashboardFilters = List.generate(
    _scopes.length,
    (_) => FilterSelection(),
  );
  int get _filterTab => _selectedScopeTab;
  int get activeFilterCount => _dashboardFilters[_filterTab].count;

  Future<void> openFilters() async {
    final tab = _filterTab;
    final catalogs = AppSettings.of(context).filters;
    final result = await Navigator.of(context).push<FilterSelection>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ApiFilterSheet(
          translationPage: tab == 0
              ? 'dashboard_plenary'
              : 'dashboard_working_group',
          initial: _dashboardFilters[tab],
          load: () => catalogs.dashboard(
            _scopes[tab].name,
            progressReportId: _reportId,
            year: _dashboardFilters[tab]['local.year'].firstOrNull,
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      _dashboardFilters[tab] = result;
    });
  }

  int? get _reportId => int.tryParse(
    _dashboardFilters[_filterTab].toQuery()['progressReportId'] ?? '',
  );

  @override
  Widget build(BuildContext context) {
    return PswgDataLoader(
      selection: _dashboardFilters[_filterTab],
      progressReportId: _reportId,
      scope: _scope,
      builder: _buildContent,
    );
  }

  Widget _buildContent(BuildContext context) {
    final moduleType = AppSettings.of(context).moduleType;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showTitle =
        moduleType != AppModuleType.cdcSecretariat ||
        _scope == DashboardScope.overview;
    final filterInTitle = showTitle && widget.showFilterButton;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showAppHeader) const AppHeader(),
        Expanded(
          child: ColoredBox(
            color: isDark ? AppColors.darkBackground : const Color(0xFFF5F7FB),
            child: Material(
              color: Colors.transparent,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (filterInTitle) ...[
                      Row(
                        children: [
                          Expanded(
                            child: _ScopeTitle(
                              selectedIndex: _selectedScopeTab,
                            ),
                          ),
                          const SizedBox(width: 12),
                          DashboardFilterButton(
                            onTap: openFilters,
                            activeCount: activeFilterCount,
                          ),
                        ],
                      ),
                      if (!widget.showScopeSelector) const SizedBox(height: 14),
                    ] else if (showTitle)
                      _ScopeTitle(selectedIndex: _selectedScopeTab),
                    if (widget.showScopeSelector ||
                        (widget.showFilterButton && !filterInTitle)) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (widget.showScopeSelector)
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: _ScopeSelector(
                                  selectedIndex: _selectedScopeTab,
                                  onSelected: (index) {
                                    setState(() => _selectedScopeTab = index);
                                  },
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          if (widget.showFilterButton && !filterInTitle)
                            DashboardFilterButton(
                              onTap: openFilters,
                              activeCount: activeFilterCount,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    SharedDashboardCharts(
                      plenary: _scope == DashboardScope.plenary,
                      percentageDecimalPlaces: _scope == DashboardScope.overview
                          ? 0
                          : 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class DashboardLoadingScreen extends StatefulWidget {
  const DashboardLoadingScreen({super.key});

  @override
  State<DashboardLoadingScreen> createState() => _DashboardLoadingScreenState();
}

class _DashboardLoadingScreenState extends State<DashboardLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget skeleton({
    required double width,
    required double height,
    double radius = 8,
  }) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment(-1 + _controller.value * 2, 0),
              end: Alignment(1 + _controller.value * 2, 0),
              colors: isDark
                  ? const [
                      Color(0xFF191B24),
                      Color(0xFF283143),
                      Color(0xFF191B24),
                    ]
                  : const [
                      Color(0xFFE2E2E2),
                      Color(0xFFF2F2F2),
                      Color(0xFFE2E2E2),
                    ],
            ),
          ),
        );
      },
    );
  }

  Widget cardSkeleton({double height = 72}) {
    return Container(
      width: double.infinity,
      height: height,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          skeleton(width: 80, height: 10, radius: 4),
          const SizedBox(height: 10),
          skeleton(width: 110, height: 14, radius: 4),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBackground(context),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  skeleton(width: 120, height: 26, radius: 6),
                  const Spacer(),
                  skeleton(width: 32, height: 32, radius: 16),
                ],
              ),
              const SizedBox(height: 58),
              skeleton(width: 158, height: 16, radius: 8),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: cardSkeleton()),
                  const SizedBox(width: 10),
                  Expanded(child: cardSkeleton()),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: cardSkeleton()),
                  const SizedBox(width: 10),
                  Expanded(child: cardSkeleton()),
                ],
              ),
              const SizedBox(height: 10),
              cardSkeleton(height: 92),
              const SizedBox(height: 24),
              skeleton(width: 235, height: 10, radius: 8),
              const SizedBox(height: 16),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.cardBackground(context),
                    border: Border.all(color: AppColors.border(context)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: skeleton(
                              width: 206,
                              height: 206,
                              radius: 120,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Column(
                            children: [
                              skeleton(width: 102, height: 6, radius: 4),
                              const SizedBox(height: 14),
                              skeleton(width: 102, height: 6, radius: 4),
                            ],
                          ),
                          const Spacer(),
                          Column(
                            children: [
                              skeleton(width: 102, height: 6, radius: 4),
                              const SizedBox(height: 14),
                              skeleton(width: 102, height: 6, radius: 4),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        height: 82,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        decoration: BoxDecoration(
          color: AppColors.cardBackground(context),
          border: Border.all(color: AppColors.border(context)),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            5,
            (_) => Column(
              children: [
                skeleton(width: 30, height: 30, radius: 5),
                const SizedBox(height: 10),
                skeleton(width: 62, height: 6, radius: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

List<String> _dashboardScopeLabels(AppLocalizations l10n) => [
  l10n.text('plenary'),
  l10n.api(
    l10n.module == AppModuleType.lineMinistry
        ? 'dashboard.working_group'
        : 'dashboard_working_group.title',
    fallback: l10n.text('workingGroup'),
  ),
  l10n.language == AppLanguage.khmer
      ? l10n.text('gpsfOverview')
      : l10n.api(
          'dashboard_overview.title',
          fallback: l10n.text('gpsfOverview'),
        ),
];

class _ScopeTitle extends StatelessWidget {
  const _ScopeTitle({required this.selectedIndex});

  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final labels = _dashboardScopeLabels(l10n);

    return Text(
      labels[selectedIndex],
      style: TextStyle(
        color: colors.onSurface,
        fontSize: 18,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _ScopeSelector extends StatefulWidget {
  const _ScopeSelector({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  State<_ScopeSelector> createState() => _ScopeSelectorState();
}

class _ScopeSelectorState extends State<_ScopeSelector>
    with WidgetsBindingObserver {
  Map<String, String> _privateSectorLabels = const {};
  (AppSettingsController, AppLanguage, AppModuleType, int?)? _identity;
  ModalRoute<dynamic>? _route;
  Timer? _timer;
  int _generation = 0;
  bool _loading = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = AppSettings.of(context);
    _route = ModalRoute.of(context);
    final identity = (
      settings,
      settings.language,
      settings.moduleType,
      settings.currentUser?.id,
    );
    if (identity == _identity) return;
    _identity = identity;
    _generation++;
    _loading = false;
    _privateSectorLabels = settings.dashboardScopeLabels.cached(
      settings.language,
    );
    _timer?.cancel();
    if (settings.moduleType == AppModuleType.lineMinistry) {
      _timer = Timer.periodic(
        TranslationSync.refreshInterval,
        (_) => unawaited(_refreshLabels()),
      );
      unawaited(_refreshLabels());
    }
  }

  Future<void> _refreshLabels() async {
    final identity = _identity;
    if (!mounted ||
        !_foreground ||
        _route?.isCurrent == false ||
        _loading ||
        identity == null ||
        identity.$3 != AppModuleType.lineMinistry) {
      return;
    }
    final generation = _generation;
    _loading = true;
    try {
      final labels = await identity.$1.dashboardScopeLabels.refresh(
        identity.$2,
      );
      if (!mounted || generation != _generation) return;
      setState(() => _privateSectorLabels = labels);
    } on Exception {
      // Keep the last successful labels until the next foreground refresh.
    } finally {
      if (mounted && generation == _generation) _loading = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) unawaited(_refreshLabels());
  }

  @override
  void dispose() {
    _generation++;
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Ministry scope pills share PSWG labels; the page keeps its role dictionary.
    final labels = _dashboardScopeLabels(
      l10n.module == AppModuleType.lineMinistry
          ? AppLocalizations(l10n.language, dictionary: _privateSectorLabels)
          : l10n,
    );

    return Container(
      height: 30,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkPrimaryContainer : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE8EBF0),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final index
              in l10n.module == AppModuleType.cdcSecretariat
                  ? const [2, 1]
                  : const [2, 0, 1])
            _ScopePill(
              key: ValueKey('dashboard-scope-$index'),
              label: labels[index],
              selected: widget.selectedIndex == index,
              onTap: () => widget.onSelected(index),
            ),
        ],
      ),
    );
  }
}

class _ScopePill extends StatelessWidget {
  const _ScopePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 24,
        constraints: const BoxConstraints(minWidth: 64),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent(context) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : (AppColors.isDark(context)
                      ? const Color(0xFFB9D7ED)
                      : AppColors.primary),
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class DashboardFilterButton extends StatelessWidget {
  const DashboardFilterButton({
    super.key,
    required this.onTap,
    required this.activeCount,
  });

  final VoidCallback onTap;
  final int activeCount;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: Alignment.centerRight,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : const Color(0xFFE3E7EC),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppLocalizations.of(context).text('filter'),
                style: const TextStyle(
                  color: AppColors.mutedText,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (activeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.accent(context),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    AppLocalizations.of(context).number(activeCount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 7),
              Icon(
                Icons.filter_list,
                color: Theme.of(context).colorScheme.onSurface,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cards =
        PswgDataScope.maybeOf(context)?.cards ?? const <String, int?>{};
    final totalIssues = '${cards['totalIssues'] ?? '—'}';
    String fraction(String key) =>
        cards[key] == null || cards['totalIssues'] == null
        ? '—'
        : '${cards[key]}/$totalIssues';
    final solved = fraction('solved');
    final inProgress = fraction('inProgress');
    final notAddressed = fraction('notAddressed');
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.26,
      children: [
        _MetricCard(
          label: l10n.text('totalIssues'),
          value: totalIssues,
          background: const Color(0xFFDDEEFF),
          icon: Icons.library_books_outlined,
        ),
        _MetricCard(
          label: l10n.text('solved'),
          value: solved,
          background: const Color(0xFFE5FAEF),
          icon: Icons.fact_check_outlined,
        ),
        _MetricCard(
          label: l10n.text('inProgress'),
          value: inProgress,
          background: const Color(0xFFFFF8DC),
          icon: Icons.add_box_outlined,
        ),
        _MetricCard(
          label: l10n.text('notAddressed'),
          value: notAddressed,
          background: const Color(0xFFFFEEEE),
          icon: Icons.assignment_late_outlined,
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.background,
    required this.icon,
  });

  final String label;
  final String value;
  final Color background;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 10, 9),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark
                        ? AppColors.secondaryText(context)
                        : AppColors.mutedText,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppLocalizations.of(context).number(value),
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF27364A),
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkBorder
                  : Colors.white.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: isDark ? const Color(0xFFE3E8EF) : const Color(0xFF4C5563),
              size: 21,
            ),
          ),
        ],
      ),
    );
  }
}

class _WideMetricCard extends StatelessWidget {
  const _WideMetricCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(minHeight: 30),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE0E5EB),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.text('totalPrimaryAgencies'),
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppLocalizations.of(context).number(
                    PswgDataScope.maybeOf(
                          context,
                        )?.cards['totalPrimaryAgencies'] ??
                        '—',
                  ),
                  style: TextStyle(
                    color: isDark ? Colors.white : const Color(0xFF27364A),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkBorder : const Color(0xFFF4F6F8),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.calendar_month_outlined,
              color: isDark ? const Color(0xFFE3E8EF) : const Color(0xFF4C5563),
              size: 23,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardTabs extends StatelessWidget {
  const _DashboardTabs({
    required this.selectedIndex,
    required this.onSelected,
    this.plenary = false,
  });
  final bool plenary;

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tabs = [
      l10n.text('overall'),
      l10n.text('agencies'),
      l10n.text('workingGroup'),
      l10n.text('categories'),
    ];

    Widget tab(int index) => InkWell(
      onTap: () => onSelected(index),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selectedIndex == index
              ? AppColors.accent(context)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          tabs[index],
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            color: selectedIndex == index ? Colors.white : AppColors.mutedText,
            fontSize: 12,
            fontWeight: selectedIndex == index
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
    );
    return Container(
      height: 38,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : const Color(0xFFE8EBF0),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: List.generate(tabs.length, tab)),
      ),
    );
  }
}

class _StatusTabContent extends StatelessWidget {
  const _StatusTabContent({
    required this.selectedIndex,
    required this.plenary,
    required this.percentageDecimalPlaces,
  });

  final int selectedIndex;
  final bool plenary;
  final int percentageDecimalPlaces;

  @override
  Widget build(BuildContext context) {
    return switch (selectedIndex) {
      1 => const AgenciesTab(showStatusBreakdown: true),
      2 => const WorkingGroupTab(),
      3 => plenary ? const PlenaryCategoriesTab() : const CategoriesTab(),
      _ => OverallTab(
        plenary: plenary,
        percentageDecimalPlaces: percentageDecimalPlaces,
      ),
    };
  }
}

class SharedDashboardCharts extends StatefulWidget {
  const SharedDashboardCharts({
    super.key,
    required this.plenary,
    this.percentageDecimalPlaces = 2,
  });
  final bool plenary;
  final int percentageDecimalPlaces;
  @override
  State<SharedDashboardCharts> createState() => _SharedDashboardChartsState();
}

class _SharedDashboardChartsState extends State<SharedDashboardCharts> {
  int _selectedStatusTab = 0;
  String _statusTitleKey(int index, AppLocalizations l10n) =>
      l10n.text(switch (index) {
        1 => 'agencies',
        2 => 'workingGroup',
        3 => widget.plenary ? 'measureCategory' : 'categoriesOfIssues',
        _ => 'overallStatus',
      });
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final dashboard = PswgDataScope.stateOf(context);
    final hasData = dashboard?.data.cards.isNotEmpty ?? false;
    if (!hasData && dashboard?.loading == true) {
      return const SizedBox(
        height: 280,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = Column(
      children: [
        Text(l10n.text('dashboardLoadError'), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        TextButton(
          onPressed: dashboard?.onRetry,
          child: Text(l10n.text('retry')),
        ),
      ],
    );
    if (!hasData) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Center(child: error),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (dashboard?.failed == true) error,
        const _MetricGrid(),
        const SizedBox(height: 8),
        const _WideMetricCard(),
        const SizedBox(height: 20),
        _DashboardTabs(
          plenary: widget.plenary,
          selectedIndex: _selectedStatusTab,
          onSelected: (index) {
            setState(() => _selectedStatusTab = index);
          },
        ),
        const SizedBox(height: 14),
        Text(
          _statusTitleKey(_selectedStatusTab, l10n),
          style: TextStyle(
            color: colors.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        _StatusTabContent(
          selectedIndex: _selectedStatusTab,
          plenary: widget.plenary,
          percentageDecimalPlaces: widget.percentageDecimalPlaces,
        ),
      ],
    );
  }
}
