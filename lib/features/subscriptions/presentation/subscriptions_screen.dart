import 'package:drift/drift.dart' hide Column;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/database/app_database.dart';
import '../../../core/notifications/notification_ids.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_empty_state.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';

class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  Future<void> _showForm(
    BuildContext context,
    WidgetRef ref, {
    Subscription? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final providerCtrl = TextEditingController(text: existing?.provider ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null && existing.amountPaise > 0
          ? CurrencyFormatter.formatRupeesPlain(existing.amountPaise)
          : '',
    );
    var category = existing?.category ?? 'domain';
    var cycle = existing?.billingCycle ?? 'yearly';
    var alertDays = existing?.alertDaysBefore ?? 7;
    var renewalDate =
        existing?.renewalDate ?? DateTime.now().add(const Duration(days: 30));

    await showFlowlySheet(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => FlowlySheetContainer(
          title: existing == null ? 'New Subscription' : 'Edit Subscription',
          subtitle: 'Domain, hosting, SSL & SaaS renewal alerts',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FlowlyTextField(
                controller: nameCtrl,
                label: 'Name (e.g. client.in)',
                validator: (v) => Validators.requiredText(v, label: 'Name'),
                autofocus: existing == null,
              ),
              const SizedBox(height: AppTokens.s12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in const [
                    ('domain', 'Domain'),
                    ('hosting', 'Hosting'),
                    ('ssl', 'SSL'),
                    ('software', 'Software'),
                    ('other', 'Other'),
                  ])
                    FlowlyChip(
                      label: c.$2,
                      compact: true,
                      selected: category == c.$1,
                      onTap: () => setModalState(() => category = c.$1),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyTextField(
                controller: providerCtrl,
                label: 'Provider (e.g. Cloudflare, Hostinger)',
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyTextField(
                controller: amountCtrl,
                label: 'Renewal cost (₹)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppTokens.s12),
              Wrap(
                spacing: 6,
                children: [
                  for (final cy in const ['monthly', 'quarterly', 'yearly'])
                    FlowlyChip(
                      label: cy,
                      compact: true,
                      selected: cycle == cy,
                      onTap: () => setModalState(() => cycle = cy),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s12),
              FlowlyChip(
                icon: Icons.event_rounded,
                label: 'Renews: ${FlowlyDateUtils.friendlyDate(renewalDate)}',
                selected: true,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: renewalDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 60)),
                    lastDate: DateTime.now().add(const Duration(days: 1825)),
                  );
                  if (picked != null) {
                    setModalState(() => renewalDate = picked);
                  }
                },
              ),
              const SizedBox(height: AppTokens.s12),
              Text('Alert days before', style: context.textStyles.labelMedium),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  for (final d in const [3, 7, 14, 30])
                    FlowlyChip(
                      label: '${d}d',
                      compact: true,
                      selected: alertDays == d,
                      onTap: () => setModalState(() => alertDays = d),
                    ),
                ],
              ),
              const SizedBox(height: AppTokens.s24),
              FlowlyButton(
                label: existing == null ? 'Save Renewal' : 'Update Renewal',
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final db = ref.read(databaseProvider);
                  final notifs = ref.read(notificationServiceProvider);
                  final paise =
                      CurrencyFormatter.parseToPaise(amountCtrl.text) ?? 0;
                  int id;
                  if (existing == null) {
                    id = await db.addSubscription(
                      SubscriptionsCompanion.insert(
                        name: nameCtrl.text.trim(),
                        category: Value(category),
                        provider: Value(providerCtrl.text.trim()),
                        amountPaise: Value(paise),
                        billingCycle: Value(cycle),
                        renewalDate: renewalDate,
                        alertDaysBefore: Value(alertDays),
                      ),
                    );
                  } else {
                    id = existing.id;
                    await db.updateSubscriptionById(
                      id,
                      SubscriptionsCompanion(
                        name: Value(nameCtrl.text.trim()),
                        category: Value(category),
                        provider: Value(providerCtrl.text.trim()),
                        amountPaise: Value(paise),
                        billingCycle: Value(cycle),
                        renewalDate: Value(renewalDate),
                        alertDaysBefore: Value(alertDays),
                      ),
                    );
                  }
                  final saved = await (db.select(
                    db.subscriptions,
                  )..where((t) => t.id.equals(id))).getSingle();
                  await notifs.scheduleSubscription(saved);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    providerCtrl.dispose();
    amountCtrl.dispose();
  }

  IconData _iconFor(String cat) => switch (cat) {
    'domain' => Icons.language_rounded,
    'hosting' => Icons.dns_rounded,
    'ssl' => Icons.verified_user_rounded,
    'software' => Icons.apps_rounded,
    _ => Icons.autorenew_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subs = ref.watch(subscriptionsProvider).value ?? const <Subscription>[];
    final today = FlowlyDateUtils.startOfDay(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscriptions'),
        actions: [
          IconButton(
            onPressed: () => _showForm(context, ref),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: subs.isEmpty
          ? FlowlyEmptyState(
              icon: Icons.dns_rounded,
              title: 'No renewals tracked yet',
              message:
                  'Track domains, hosting, SSL & tools with automatic renewal alerts.',
              actionLabel: 'Add Subscription',
              onAction: () => _showForm(context, ref),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppTokens.s16),
              itemCount: subs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final sub = subs[i];
                final daysLeft = FlowlyDateUtils.startOfDay(
                  sub.renewalDate,
                ).difference(today).inDays;
                final urgencyColor = daysLeft <= 0
                    ? AppColors.danger
                    : daysLeft <= sub.alertDaysBefore
                    ? AppColors.warning
                    : AppColors.accent;

                return FlowlySwipeTile(
                  tileKey: ValueKey('sub_${sub.id}'),
                  completeLabel: 'Renewed',
                  completeIcon: Icons.autorenew_rounded,
                  onComplete: () async {
                    final db = ref.read(databaseProvider);
                    await db.markSubscriptionRenewed(sub.id);
                    final updated = await (db.select(
                      db.subscriptions,
                    )..where((t) => t.id.equals(sub.id))).getSingle();
                    await ref
                        .read(notificationServiceProvider)
                        .scheduleSubscription(updated);
                  },
                  onDelete: () async {
                    for (var slot = 0; slot < 3; slot++) {
                      await ref.read(notificationServiceProvider).cancel(
                        NotificationIds.subscription(sub.id, slot: slot),
                      );
                    }
                    await ref
                        .read(databaseProvider)
                        .deleteSubscriptionById(sub.id);
                  },
                  child: FlowlyCard(
                    onTap: () => _showForm(context, ref, existing: sub),
                    child: Row(
                      children: [
                        FlowlyIconBox(
                          icon: _iconFor(sub.category),
                          color: urgencyColor,
                        ),
                        const SizedBox(width: AppTokens.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                sub.name,
                                style: context.textStyles.titleSmall,
                              ),
                              Text(
                                [
                                  sub.category.toUpperCase(),
                                  if (sub.provider.isNotEmpty) sub.provider,
                                  CurrencyFormatter.formatPaise(
                                    sub.amountPaise,
                                  ),
                                ].join(' • '),
                                style: context.textStyles.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            FlowlyBadge(
                              label: daysLeft < 0
                                  ? '${daysLeft.abs()}d overdue'
                                  : daysLeft == 0
                                  ? 'Today'
                                  : '${daysLeft}d left',
                              color: urgencyColor,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              FlowlyDateUtils.friendlyDate(sub.renewalDate),
                              style: context.textStyles.labelSmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
