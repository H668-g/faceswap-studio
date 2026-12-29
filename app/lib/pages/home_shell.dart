import 'package:faceswap_studio/core/theme/app_theme.dart';
import 'package:faceswap_studio/models/app_settings.dart';
import 'package:faceswap_studio/pages/about_page.dart';
import 'package:faceswap_studio/pages/settings_page.dart';
import 'package:faceswap_studio/pages/workbench_page.dart';
import 'package:faceswap_studio/services/settings_service.dart';
import 'package:faceswap_studio/widgets/compliance_dialog.dart';
import 'package:flutter/material.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.initialSettings,
    required this.settingsService,
  });

  final AppSettings initialSettings;
  final SettingsService settingsService;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late AppSettings _settings;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings;
    if (!_settings.hasAcceptedDisclaimer) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _promptFirstLaunchDisclaimer();
      });
    }
  }

  Future<void> _promptFirstLaunchDisclaimer() async {
    if (!mounted) return;
    final accepted = await ComplianceDialog.show(
      context,
      requireConfirmation: true,
    );
    if (accepted && mounted) {
      _updateSettings(_settings.copyWith(hasAcceptedDisclaimer: true));
    }
  }

  void _updateSettings(AppSettings updated) {
    setState(() => _settings = updated);
    widget.settingsService.save(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          WorkbenchPage(
            settings: _settings,
            onSettingsChanged: _updateSettings,
            onOpenSettingsTab: () => setState(() => _currentIndex = 1),
          ),
          SettingsPage(
            settings: _settings,
            onSettingsChanged: _updateSettings,
          ),
          const AboutPage(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => setState(() => _currentIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome_rounded),
              label: '工作台',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune_rounded),
              label: '设置',
            ),
            NavigationDestination(
              icon: Icon(Icons.shield_outlined),
              selectedIcon: Icon(Icons.shield_rounded),
              label: '关于',
            ),
          ],
        ),
      ),
    );
  }
}
