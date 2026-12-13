import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/notification_provider.dart';
import '../services/notification_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<NotificationProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil ve Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text(
                  settings.userName.isEmpty
                      ? 'K'
                      : settings.userName[0].toUpperCase(),
                ),
              ),
              title: Text(
                settings.userName,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text('MediTrack kullanıcı profili'),
              trailing: IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final controller = TextEditingController(
                    text: settings.userName,
                  );
                  final name = await showDialog<String>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Kullanıcı adı'),
                      content: TextField(
                        controller: controller,
                        decoration: const InputDecoration(labelText: 'Adınız'),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Vazgeç'),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.pop(context, controller.text),
                          child: const Text('Kaydet'),
                        ),
                      ],
                    ),
                  );
                  if (name != null) await settings.setUserName(name);
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Bildirimler'),
                  subtitle: const Text('İlaç ve randevu hatırlatmaları'),
                  value: settings.notificationsEnabled,
                  onChanged: (value) async {
                    await settings.setNotificationsEnabled(value);
                    if (value) {
                      final granted = await NotificationService.instance
                          .requestPermission();
                      if (!granted && context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Bildirim izni verilmedi'),
                          ),
                        );
                    } else {
                      await NotificationService.instance.cancelAll();
                    }
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Hatırlatma sesi'),
                  subtitle: const Text('Bildirim sesi tercihi'),
                  value: settings.reminderSound,
                  onChanged: settings.setReminderSound,
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Koyu tema'),
                  subtitle: const Text('Koyu görünüm'),
                  value: settings.darkTheme,
                  onChanged: settings.setDarkTheme,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Uygulama hakkında'),
              subtitle: const Text(
                'MediTrack 1.0.0 • İlaç takibi ve randevu yönetimi',
              ),
              onTap: () {
                showAboutDialog(
                  context: context,
                  applicationName: 'MediTrack',
                  applicationVersion: '1.0.0',
                  applicationLegalese:
                      'İlaç kullanım takibi için yardımcı bir uygulamadır.',
                  children: const [
                    Text('Bu uygulama kesin tıbbi tavsiye yerine geçmez.'),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
