import 'dart:convert';
import 'dart:io';
import 'package:gpsf_app/features/shared/meetings/data/meeting_request.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:gpsf_app/core/app_settings.dart';
import 'package:gpsf_app/core/config/module_config.dart';
import 'package:gpsf_app/core/network/api_client.dart';
import 'package:gpsf_app/features/auth/data/auth_repository.dart';
import 'package:gpsf_app/features/shared/meetings/data/meeting_requests_repository.dart';
import 'package:gpsf_app/features/shared/meetings/widgets/meeting_requests_list.dart';
import 'package:gpsf_app/screens/meeting/meeting_screen.dart';
import 'package:gpsf_app/translations/app_language.dart';
import 'package:gpsf_app/translations/app_localizations.dart';

void main() {
  test('request issues retain working group and ordered ministry logos', () {
    final request = MeetingRequest({
      'id': 11,
      'user': {
        'name': 'PSWG Secretariat A',
        'stakeholders': [
          {
            'stakeholder': {'name': 'Agriculture & Agro-Industry'},
          },
        ],
      },
      'issues': [
        {
          'id': 1,
          'title': 'Issue',
          'governmentAgencies': [
            {
              'agencyOrder': 3,
              'stakeholder': {'name': 'MEF', 'logo': '/mef.png'},
            },
            {
              'agencyOrder': 1,
              'stakeholder': {'name': 'MAFF', 'logo': '/maff.png'},
            },
          ],
        },
      ],
    });
    expect(request.submittedBy, 'PSWG Secretariat A');
    final issue = request.issues.single;
    expect(issue.submittedBy, 'Agriculture & Agro-Industry');
    expect(issue.agencyNamesByOrder, {1: 'MAFF', 3: 'MEF'});
    expect(issue.agencyLogosByOrder[1], '/maff.png');
    expect(issue.agencyNamesByOrder.containsKey(2), isFalse);
  });
  final fixture = File(
    'test/fixtures/meeting_requests.json',
  ).readAsStringSync();
  test(
    'maps direct array, nested string attachments, Khmer and missing fields',
    () async {
      final api = ApiClient(
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/meeting-requests');
          return http.Response.bytes(
            utf8.encode(jsonEncode(jsonDecode(fixture))),
            200,
          );
        }),
      );
      addTearDown(api.close);
      final items = await MeetingRequestsRepository(api).getRequests();
      expect(items.map((item) => item.id), [4, 3]);
      expect(items.first.title, 'សំណើសុំរៀបចំកិច្ចប្រជុំ');
      expect(items.first.attachmentCount, 2);
      expect(items.first.issuesCount, 2);
      expect(items.first.description, 'Meeting description & details');
      expect(items.first.issues.first.attachmentCount, 1);
      expect(items.first.issues.last.recommendation, 'Nested recommendation');
      expect(items.last.meetingDate, isNull);
      expect(items.last.attachmentCount, 0);
    },
  );
  for (final role in AppModuleType.values) {
    testWidgets('$role meeting request list applies its draft visibility', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final pages = <int>[];
      final rows = [
        {'id': 101, 'title': 'Draft request', 'status': 'DRAFT'},
        {'id': 102, 'title': 'Drafted request', 'status': 'DRAFTED'},
        {
          'id': 103,
          'title': 'Submitted request',
          'titleKh': 'សំណើដែលបានដាក់ស្នើ',
          'status': 'SUBMITTED',
        },
        {'id': 104, 'title': 'Under review request', 'status': 'UNDER_REVIEW'},
      ];
      final settings =
          AppSettingsController(
              authRepository: AuthRepository(
                ApiClient(
                  client: MockClient((request) async {
                    expect(request.url.path, '/api/v1/meeting-requests');
                    final page = int.parse(
                      request.url.queryParameters['page']!,
                    );
                    pages.add(page);
                    return http.Response.bytes(
                      utf8.encode(
                        jsonEncode({
                          'success': true,
                          'data': page == 1
                              ? rows.take(2).toList()
                              : rows.skip(2).toList(),
                          'meta': {'totalPages': 2},
                        }),
                      ),
                      200,
                    );
                  }),
                ),
              ),
            )
            ..setLanguage(AppLanguage.english)
            ..setModuleType(role);
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        AppSettings(
          controller: settings,
          child: const MaterialApp(home: Scaffold(body: MeetingScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(pages, [1, 2]);
      final drafts = role == AppModuleType.lineMinistry
          ? findsNothing
          : findsOneWidget;
      expect(find.text('Draft request'), drafts);
      expect(find.text('Drafted request'), drafts);
      expect(find.text('Submitted request'), findsOneWidget);
      expect(find.text('Under review request'), findsOneWidget);
      if (role == AppModuleType.cdcSecretariat) {
        settings.setLanguage(AppLanguage.khmer);
        await tester.pumpAndSettle();
        expect(find.text('សំណើដែលបានដាក់ស្នើ'), findsOneWidget);
        expect(find.text('Submitted request'), findsNothing);
        settings.setLanguage(AppLanguage.english);
        await tester.pumpAndSettle();
        expect(find.text('Submitted request'), findsOneWidget);
        expect(pages, [1, 2]);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('$role loads meeting cards and nested issue details', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var calls = 0;
      final settings =
          AppSettingsController(
              authRepository: AuthRepository(
                ApiClient(
                  client: MockClient((request) async {
                    calls++;
                    expect(request.url.path, '/api/v1/meeting-requests');
                    return http.Response(fixture, 200);
                  }),
                ),
              ),
            )
            ..setLanguage(AppLanguage.english)
            ..setModuleType(role);
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        AppSettings(
          controller: settings,
          child: const MaterialApp(home: Scaffold(body: MeetingScreen())),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Scheduled'), findsOneWidget);
      expect(find.text('Another meeting request'), findsOneWidget);
      expect(find.text('2 Attachments'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      settings.setLanguage(AppLanguage.khmer);
      await tester.pumpAndSettle();
      expect(find.text('២'), findsOneWidget);
      expect(find.text('2'), findsNothing);
      settings.setLanguage(AppLanguage.english);
      await tester.pumpAndSettle();
      expect(find.text('2'), findsOneWidget);
      expect(find.text('២'), findsNothing);
      await tester.tap(find.text('សំណើសុំរៀបចំកិច្ចប្រជុំ'));
      await tester.pumpAndSettle();
      expect(find.text('Meeting description & details'), findsOneWidget);
      expect(find.text('meeting_request_latter.pdf'), findsOneWidget);
      await tester.tap(find.text('All Issues'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Second meeting issue'));
      await tester.tap(find.text('Second meeting issue'));
      await tester.pumpAndSettle();
      expect(
        find.text('Nested recommendation', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('PSWG request and issue content follow language changes', (
    tester,
  ) async {
    final payload = {
      'success': true,
      'data': [
        {
          'id': 16,
          'title': 'Test Google Translate',
          'titleKh': 'សាកល្បង Google បកប្រែ',
          'description': '<p>Request description</p>',
          'descriptionKh': '<p>ការពិពណ៌នាអំពីសំណើ</p>',
          'status': 'SUBMITTED',
          'issues': [
            {
              'id': 246,
              'title': 'Issue title',
              'titleKh': 'ចំណងជើងបញ្ហា',
              'description': '<p>Issue description</p>',
              'descriptionKh': '<p>ការពិពណ៌នាអំពីបញ្ហា</p>',
              'recommendation': '<p>Recommendation text</p>',
              'recommendationKh': '<p>អនុសាសន៍សម្រាប់ដោះស្រាយ</p>',
            },
          ],
        },
      ],
    };
    var calls = 0;
    final settings =
        AppSettingsController(
            authRepository: AuthRepository(
              ApiClient(
                client: MockClient((request) async {
                  expect(request.url.path, '/api/v1/meeting-requests');
                  calls++;
                  return http.Response.bytes(
                    utf8.encode(jsonEncode(payload)),
                    200,
                  );
                }),
              ),
            ),
          )
          ..setModuleType(AppModuleType.privateSector)
          ..setLanguage(AppLanguage.english);
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      AppSettings(
        controller: settings,
        child: const MaterialApp(home: Scaffold(body: MeetingScreen())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Test Google Translate'), findsOneWidget);
    settings.setLanguage(AppLanguage.khmer);
    await tester.pumpAndSettle();
    await tester.tap(find.text('សាកល្បង Google បកប្រែ'));
    await tester.pumpAndSettle();
    expect(find.text('ការពិពណ៌នាអំពីសំណើ'), findsOneWidget);
    settings.setLanguage(AppLanguage.english);
    await tester.pumpAndSettle();
    expect(find.text('Test Google Translate'), findsOneWidget);
    expect(find.text('Request description'), findsOneWidget);
    await tester.tap(find.text('All Issues'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Issue title'));
    await tester.pumpAndSettle();
    expect(
      find.text('Recommendation text', findRichText: true),
      findsOneWidget,
    );
    settings.setLanguage(AppLanguage.khmer);
    await tester.pumpAndSettle();
    expect(find.text('ចំណងជើងបញ្ហា'), findsWidgets);
    expect(
      find.text('អនុសាសន៍សម្រាប់ដោះស្រាយ', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Issue title'), findsNothing);
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('ministry request details follow language changes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var calls = 0;
    final settings = AppSettingsController(
      authRepository: AuthRepository(
        ApiClient(
          client: MockClient((_) async {
            calls++;
            return http.Response(
              fixture.replaceAll('SCHEDULED', 'COMPLETED'),
              200,
            );
          }),
        ),
      ),
    )..setModuleType(AppModuleType.lineMinistry);
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      AppSettings(
        controller: settings,
        child: const MaterialApp(home: Scaffold(body: MeetingScreen())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('សំណើសុំរៀបចំកិច្ចប្រជុំ'));
    await tester.pumpAndSettle();
    for (final language in [
      AppLanguage.khmer,
      AppLanguage.english,
      AppLanguage.khmer,
    ]) {
      settings.setLanguage(language);
      await tester.pumpAndSettle();
      final l10n = AppLocalizations(language);
      for (final key in [
        'meetingRequestDetails',
        'submittedDate',
        'status',
        'governmentAgency',
        'meetingRequestDocument',
        'descriptions',
        'allIssues',
        'completed',
      ]) {
        expect(find.text(l10n.text(key)), findsOneWidget);
      }
      expect(
        find.text(
          '${l10n.text('submittedBy')} : PSWG Secretariat A',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('Meeting description & details'), findsOneWidget);
      expect(find.text('meeting_request_latter.pdf'), findsOneWidget);
      expect(find.text('COMPLETED'), findsNothing);
    }
    expect(calls, 1);
    expect(tester.takeException(), isNull);
  });
  testWidgets('failed request retries and empty response has no demo cards', (
    tester,
  ) async {
    var calls = 0;
    final settings = AppSettingsController(
      authRepository: AuthRepository(
        ApiClient(
          client: MockClient((_) async {
            calls++;
            return calls == 1
                ? http.Response('{}', 500)
                : http.Response('{"success":true,"data":[]}', 200);
          }),
        ),
      ),
    )..setLanguage(AppLanguage.english);
    addTearDown(settings.dispose);
    await tester.pumpWidget(
      AppSettings(
        controller: settings,
        child: MaterialApp(
          home: Scaffold(
            body: MeetingRequestsList(itemBuilder: (item) => Text(item.title)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('No meeting requests found.'), findsOneWidget);
  });
}
