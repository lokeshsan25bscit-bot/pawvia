import 'package:material_ui/material_ui.dart';

import '../services/pawwia_store.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.onOpenProfile,
    required this.onOpenAdmin,
    required this.onLogout,
  });

  final PawwiaStore store;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenAdmin;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final user = store.currentUser;
    final settings = store.settings;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Profile Settings'),
                  subtitle: Text(user?.email ?? 'Manage account details'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onOpenProfile,
                ),
                if (user?.isAdmin == true) ...[
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('open_admin_dashboard_tile'),
                    leading: Icon(
                      Icons.admin_panel_settings_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text(
                      'Admin Dashboard',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'Manage pets, users, announcements & reports',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: onOpenAdmin,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SettingsSectionLabel('Notifications'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Community Announcements'),
                  subtitle: const Text('Events, vaccination drives & updates'),
                  value: settings.notifyAnnouncements,
                  onChanged: (v) => store.updateSettings(
                    settings.copyWith(notifyAnnouncements: v),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Pet Status Changes'),
                  subtitle: const Text('New registrations and status updates'),
                  value: settings.notifyPetStatus,
                  onChanged: (v) => store.updateSettings(
                    settings.copyWith(notifyPetStatus: v),
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Missing Pet Alerts'),
                  subtitle: const Text('Urgent local missing and found reports'),
                  value: settings.notifyMissingPets,
                  onChanged: (v) => store.updateSettings(
                    settings.copyWith(notifyMissingPets: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SettingsSectionLabel('Privacy & Appearance'),
          Card(
            child: Column(
              children: [
                if (user != null) ...[
                  SwitchListTile(
                    title: const Text('Show Contact Publicly'),
                    subtitle: const Text('Allow neighbors to view phone number'),
                    value: user.showContactPublicly,
                    onChanged: (v) => store.updateProfile(
                      name: user.name,
                      phone: user.phone,
                      location: user.location,
                      showContactPublicly: v,
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Show Address Publicly'),
                    subtitle: const Text('Share neighborhood location on profile'),
                    value: user.showAddressPublicly,
                    onChanged: (v) => store.updateProfile(
                      name: user.name,
                      phone: user.phone,
                      location: user.location,
                      showAddressPublicly: v,
                    ),
                  ),
                  const Divider(height: 1),
                ],
                SwitchListTile(
                  title: const Text('Dark Mode'),
                  subtitle: const Text('Use dark theme across the app'),
                  value: settings.darkMode,
                  onChanged: (v) =>
                      store.updateSettings(settings.copyWith(darkMode: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SettingsSectionLabel('Support'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Help & Safety Tips'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Help & Safety Tips'),
                      content: const Text(
                        '• Keep pet photos and contact numbers up to date.\n'
                        '• Use Missing Pet Alerts immediately if a pet wanders off.\n'
                        '• Always meet in well-lit public spots when returning a found pet.\n'
                        '• All data is persisted securely on this device.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('About Pawwia'),
                  subtitle: const Text('Version 1.0.0'),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Pawwia',
                    applicationVersion: '1.0.0',
                    applicationLegalese: 'Local Community Pet Directory',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            key: const Key('logout_button'),
            onPressed: () async {
              final ok = await showConfirmDialog(
                context,
                title: 'Sign Out',
                message: 'Are you sure you want to log out of Pawwia?',
                confirmLabel: 'Logout',
                destructive: true,
              );
              if (ok) {
                await store.logout();
                onLogout();
              }
            },
            icon: Icon(Icons.logout, color: theme.colorScheme.error),
            label: Text(
              'Logout',
              style: TextStyle(color: theme.colorScheme.error),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
