import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_config.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import 'edit_profile_screen.dart';

/// Shows the signed-in user's profile and account actions.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Log out?'),
          content: const Text('You will need to sign in again to place orders.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(AppStrings.logout),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && context.mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final textTheme = Theme.of(context).textTheme;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('No user signed in.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profile),
        automaticallyImplyLeading: showBackButton,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSizes.lg),
        children: [
          Center(
            child: CircleAvatar(
              radius: 44,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              backgroundImage: user.profileImage != null
                  ? NetworkImage(user.profileImage!)
                  : null,
              child: user.profileImage == null
                  ? Text(
                      user.initials,
                      style: textTheme.headlineMedium?.copyWith(
                        color: AppColors.primary,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: AppSizes.md),
          Text(
            user.fullName,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
          const SizedBox(height: AppSizes.xs),
          Text(
            user.role.label,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          if (!AppConfig.useFirebase) ...[
            const SizedBox(height: AppSizes.md),
            Text(
              AppStrings.localDemoBanner,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(fontSize: 12),
            ),
          ],
          const SizedBox(height: AppSizes.xl),
          _InfoTile(
            icon: Icons.email_outlined,
            title: AppStrings.email,
            value: user.email,
          ),
          _InfoTile(
            icon: Icons.phone_outlined,
            title: AppStrings.phone,
            value: user.phone.isEmpty ? 'Not set' : user.phone,
          ),
          _InfoTile(
            icon: Icons.location_on_outlined,
            title: 'Delivery addresses',
            value: user.addresses.isEmpty
                ? 'None saved yet'
                : '${user.addresses.length} saved',
          ),
          _InfoTile(
            icon: Icons.favorite_border,
            title: 'Favorite restaurants',
            value: user.favoriteRestaurantIds.isEmpty
                ? 'None yet'
                : '${user.favoriteRestaurantIds.length} saved',
          ),
          if (!AppConfig.useFirebase) ...[
            const SizedBox(height: AppSizes.md),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Demo Role Switcher',
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Text(
                      'Preview Customer, Admin, and Delivery dashboards '
                      '(disabled automatically when Firebase is connected).',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.sm),
                    Wrap(
                      spacing: AppSizes.sm,
                      runSpacing: AppSizes.xs,
                      children: UserRole.values.map((role) {
                        final isCurrent = user.role == role;
                        return ChoiceChip(
                          label: Text(role.label),
                          selected: isCurrent,
                          selectedColor: AppColors.primary,
                          showCheckmark: false,
                          labelStyle: TextStyle(
                            color: isCurrent
                                ? AppColors.textOnPrimary
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                          onSelected: (_) async {
                            if (isCurrent) return;
                            await auth.setDemoRole(role);
                            if (context.mounted) {
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                            }
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSizes.lg),
          CustomButton(
            label: AppStrings.editProfile,
            icon: Icons.edit_outlined,
            onPressed: auth.isLoading
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
                  },
          ),
          const SizedBox(height: AppSizes.sm),
          CustomButton(
            label: AppStrings.logout,
            isOutlined: true,
            icon: Icons.logout,
            isLoading: auth.isLoading,
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSizes.sm),
      child: ListTile(
        leading: Icon(icon, color: AppColors.secondary),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}
