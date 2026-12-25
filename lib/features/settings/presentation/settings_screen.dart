import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/widgets/flowly_avatar.dart';
import '../../../core/widgets/flowly_button.dart';
import '../../../core/widgets/flowly_card.dart';
import '../../../core/widgets/flowly_chip.dart';
import '../../../core/widgets/flowly_section_header.dart';
import '../../../core/widgets/flowly_sheet.dart';
import '../../../core/widgets/flowly_swipe_tile.dart';
import '../../../core/widgets/flowly_text_field.dart';
import '../data/backup_service.dart';
import '../data/csv_export_service.dart';
import '../../updater/presentation/update_dialog.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _busy = false;

  Future<void> _editProfile(Map<String, String> settings) async {
    final nameCtrl = TextEditingController(text: settings['user_name'] ?? '');
    final bizCtrl = TextEditingController(text: settings['business_name'] ?? '');
    final phoneCtrl = TextEditingController(
      text: settings['business_phone'] ?? '',
    );
    final emailCtrl = TextEditingController(
      text: settings['business_email'] ?? '',
    );
    final addrCtrl = TextEditingController(
      text: settings['business_address'] ?? '',
    );
    final gstCtrl = TextEditingController(text: settings['business_gst'] ?? '');
    final prefixCtrl = TextEditingController(
      text: settings['invoice_prefix'] ?? 'FLW',
    );

    await showFlowlySheet(
      context: context,
      builder: (ctx) => FlowlySheetContainer(
        title: 'Profile & Invoice Details',
        subtitle: 'Used in greeting & generated PDF invoices',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(controller: nameCtrl, label: 'Your name'),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(controller: bizCtrl, label: 'Business / studio name'),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(controller: phoneCtrl, label: 'Phone'),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(controller: emailCtrl, label: 'Email'),
            const SizedBox(height: AppTokens.s12),
            FlowlyTextField(
              controller: addrCtrl,
              label: 'Address',
              maxLines: 2,
            ),
            const SizedBox(height: AppTokens.s12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: FlowlyTextField(
                    controller: gstCtrl,
                    label: 'GSTIN (optional)',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FlowlyTextField(
                    controller: prefixCtrl,
                    label: 'Inv. prefix',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.s24),
            FlowlyButton(
              label: 'Save Details',
              onPressed: () async {
                final db = ref.read(databaseProvider);
                await db.setSetting('user_name', nameCtrl.text.trim());
                await db.setSetting('business_name', bizCtrl.text.trim());
                await db.setSetting('business_phone', phoneCtrl.text.trim());
                await db.setSetting('business_email', emailCtrl.text.trim());
                await db.setSetting('business_address', addrCtrl.text.trim());
                await db.setSetting('business_gst', gstCtrl.text.trim());
                if (prefixCtrl.text.trim().isNotEmpty) {
                  await db.setSetting(
                    'invoice_prefix',
                    prefixCtrl.text.trim().toUpperCase(),
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    bizCtrl.dispose();
    phoneCtrl.dispose();
    emailCtrl.dispose();
    addrCtrl.dispose();
    gstCtrl.dispose();
    prefixCtrl.dispose();
  }

  Future<void> _editWaTemplate(Map<String, String> settings) async {
    final ctrl = TextEditingController(text: settings['wa_template'] ?? '');
    await showFlowlySheet(
      context: context,
      builder: (ctx) => FlowlySheetContainer(
        title: 'WhatsApp Template',
        subtitle: 'Use {business} and {contact} placeholders',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FlowlyTextField(
              controller: ctrl,
              label: 'Default outreach message',
              maxLines: 5,
              minLines: 3,
            ),
            const SizedBox(height: AppTokens.s20),
            FlowlyButton(
              label: 'Save Template',
              onPressed: () async {
                await ref
                    .read(databaseProvider)
                    .setSetting('wa_template', ctrl.text.trim());
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _toggleAppLock(bool enable) async {
    final auth = ref.read(authServiceProvider);
    final db = ref.read(databaseProvider);
    if (enable) {
      final supported = await auth.isDeviceSupported();
      if (!supported) {
        if (mounted) {
          showFlowlyMessage(
            context,
            'Enable fingerprint or screen lock in Android settings first',
            isError: true,
          );
        }
        return;
      }
      final ok = await auth.authenticate(
        reason: 'Verify to enable Flowly App Lock',
      );
      if (!ok) return;
    }
    await db.setSetting('app_lock_enabled', enable ? 'true' : 'false');
    if (mounted) {
      showFlowlyMessage(
        context,
        enable ? 'App Lock enabled' : 'App Lock disabled',
      );
    }
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    try {
      final file = await BackupService(
        ref.read(databaseProvider),
        ref.read(fileStorageProvider),
      ).exportFullBackupZip();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Flowly Full Backup',
          text: 'Flowly offline backup (.flowly archive)',
        ),
      );
    } catch (e) {
      if (mounted) {
        showFlowlyMessage(context, 'Backup failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup() async {
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(
        dialogTitle: 'Select Flowly backup (.flowly or .json)',
        type: FileType.any,
      );
      if (files.isEmpty || files.first.path == null) return;
      final path = files.first.path!;
      await BackupService(
        ref.read(databaseProvider),
        ref.read(fileStorageProvider),
      ).importBackupFile(path);
      await ref.read(notificationServiceProvider).reconcileAll();
      if (mounted) {
        showFlowlyMessage(
          context,
          'Backup restored & alarms rescheduled!',
        );
      }
    } catch (e) {
      if (mounted) {
        showFlowlyMessage(context, 'Restore failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv(String kind) async {
    setState(() => _busy = true);
    try {
      final service = CsvExportService(
        ref.read(databaseProvider),
        ref.read(fileStorageProvider),
      );
      final file = switch (kind) {
        'money' => await service.exportTransactionsCsv(),
        'tasks' => await service.exportTasksCsv(),
        _ => await service.exportLeadsCsv(),
      };
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], subject: 'Flowly $kind CSV'),
      );
    } catch (e) {
      if (mounted) {
        showFlowlyMessage(context, 'CSV export failed: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmClearAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text(
          'This removes all tasks, expenses, clients, leads, notes & settings. Export a backup first!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete Everything',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ref.read(notificationServiceProvider).cancelAll();
    await ref.read(databaseProvider).clearAllUserData();
    if (mounted) showFlowlyMessage(context, 'All data reset to defaults');
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsMapProvider).value ?? const {};
    final themeMode = settings['theme_mode'] ?? 'dark';
    final lockEnabled = settings['app_lock_enabled'] == 'true';

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.s16),
        children: [
          const FlowlySectionHeader(title: 'Appearance'),
          const SizedBox(height: AppTokens.s8),
          FlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Theme', style: context.textStyles.titleSmall),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in const [
                      ('dark', 'Dark', Icons.dark_mode_rounded),
                      ('light', 'Light', Icons.light_mode_rounded),
                      ('system', 'System', Icons.brightness_auto_rounded),
                    ])
                      FlowlyChip(
                        label: m.$2,
                        icon: m.$3,
                        selected: themeMode == m.$1,
                        onTap: () => ref
                            .read(databaseProvider)
                            .setSetting('theme_mode', m.$1),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s20),

          const FlowlySectionHeader(title: 'Security & Notifications'),
          const SizedBox(height: AppTokens.s8),
          FlowlyCard(
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const FlowlyIconBox(
                    icon: Icons.fingerprint_rounded,
                    color: AppColors.accent,
                  ),
                  title: const Text('App Lock'),
                  subtitle: const Text('Biometric or device PIN on open'),
                  value: lockEnabled,
                  onChanged: _toggleAppLock,
                ),
                const Divider(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const FlowlyIconBox(
                    icon: Icons.alarm_on_rounded,
                    color: AppColors.warning,
                  ),
                  title: const Text('Reschedule all alarms'),
                  subtitle: const Text('Re-sync exact alarms with Android'),
                  trailing: const Icon(Icons.refresh_rounded),
                  onTap: () async {
                    final notifs = ref.read(notificationServiceProvider);
                    await notifs.requestPermissions();
                    await notifs.reconcileAll();
                    if (context.mounted) {
                      showFlowlyMessage(context, 'All alarms rescheduled!');
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s20),

          const FlowlySectionHeader(title: 'Personal & Business'),
          const SizedBox(height: AppTokens.s8),
          FlowlyCard(
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const FlowlyIconBox(
                    icon: Icons.badge_outlined,
                    color: AppColors.primary,
                  ),
                  title: const Text('Profile & Invoice Details'),
                  subtitle: Text(
                    '${settings['user_name'] ?? 'Friend'} • ${settings['business_name'] ?? 'Flowly Studio'}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editProfile(settings),
                ),
                const Divider(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const FlowlyIconBox(
                    icon: Icons.chat_rounded,
                    color: Color(0xFF1EBE5D),
                  ),
                  title: const Text('WhatsApp Message Template'),
                  subtitle: const Text('Prefilled outreach message for leads'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _editWaTemplate(settings),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s20),

          const FlowlySectionHeader(title: 'Backup & Export'),
          const SizedBox(height: AppTokens.s8),
          FlowlyCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FlowlyButton(
                  label: 'Export Full Backup (.flowly)',
                  icon: Icons.archive_rounded,
                  isLoading: _busy,
                  onPressed: _exportBackup,
                ),
                const SizedBox(height: AppTokens.s12),
                FlowlyButton(
                  label: 'Import Backup File',
                  icon: Icons.restore_rounded,
                  variant: FlowlyButtonVariant.secondary,
                  isLoading: _busy,
                  onPressed: _importBackup,
                ),
                const SizedBox(height: AppTokens.s16),
                Text('Export CSV', style: context.textStyles.labelMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FlowlyChip(
                      icon: Icons.table_view_rounded,
                      label: 'Money CSV',
                      onTap: () => _exportCsv('money'),
                    ),
                    FlowlyChip(
                      icon: Icons.table_view_rounded,
                      label: 'Tasks CSV',
                      onTap: () => _exportCsv('tasks'),
                    ),
                    FlowlyChip(
                      icon: Icons.table_view_rounded,
                      label: 'Leads CSV',
                      onTap: () => _exportCsv('leads'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.s20),
          const FlowlySectionHeader(title: 'App Updates'),
          const SizedBox(height: AppTokens.s8),
          FlowlyCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const FlowlyIconBox(
                icon: Icons.system_update_rounded,
                color: AppColors.primary,
              ),
              title: const Text('Check for Updates'),
              subtitle: Text(
                'Installed: v${ref.watch(installedVersionProvider).value ?? '...'} • Data stays safe',
              ),
              trailing: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      try {
                        final update = await ref
                            .read(updateServiceProvider)
                            .checkForUpdate(ignoreSkipped: true);
                        if (!context.mounted) return;
                        if (update == null) {
                          showFlowlyMessage(
                            context,
                            'You are on the latest version!',
                          );
                        } else {
                          await showUpdateAvailableSheet(context, update);
                        }
                      } finally {
                        if (mounted) setState(() => _busy = false);
                      }
                    },
            ),
          ),
          const SizedBox(height: AppTokens.s20),
          FlowlyButton(
            label: 'Clear All Data',
            icon: Icons.delete_forever_rounded,
            variant: FlowlyButtonVariant.danger,
            onPressed: _confirmClearAll,
          ),
          const SizedBox(height: AppTokens.s24),
        ],
      ),
    );
  }
}
