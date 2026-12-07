import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rallyloop/data/mock_data.dart';
import 'package:rallyloop/models/user_profile.dart';
import 'package:rallyloop/theme/app_colors.dart';
import 'package:rallyloop/widgets/neon_button.dart';
import 'package:rallyloop/widgets/profile_avatar.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late DoublesPosition _position;
  late String _avatarIconId;
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final user = context.read<MockData>().user;
    _nameController = TextEditingController(text: user.name);
    _ageController = TextEditingController(text: '${user.age}');
    _position = user.doublesPosition;
    _avatarIconId = user.avatarIconId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(MockData data) async {
    final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    data.updateProfile(photoBytes: bytes);
    if (mounted) setState(() {});
  }

  void _save(MockData data) {
    final age = int.tryParse(_ageController.text.trim()) ?? data.user.age;
    data.updateProfile(
      name: _nameController.text,
      age: age,
      doublesPosition: _position,
    );
    if (!data.user.hasCustomPhoto) {
      data.updateProfile(avatarIconId: _avatarIconId);
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<MockData>();
    final user = data.user;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Edit profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Center(child: ProfileAvatar(user: user, radius: 48)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => _pickPhoto(data),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Upload photo'),
              ),
              if (user.hasCustomPhoto)
                TextButton(
                  onPressed: () {
                    data.updateProfile(clearPhoto: true, avatarIconId: _avatarIconId);
                    setState(() {});
                  },
                  child: const Text('Use icon'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          const Text('Premade icons', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final option in premadeAvatarIds)
                InkWell(
                  onTap: () {
                    setState(() => _avatarIconId = option.$1);
                    data.updateProfile(avatarIconId: option.$1);
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.card,
                      border: Border.all(
                        color: !user.hasCustomPhoto && _avatarIconId == option.$1
                            ? AppColors.accent
                            : AppColors.border,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      avatarIconFor(option.$1),
                      color: AppColors.accent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Age',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          const Text('Preferred doubles position', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final position in DoublesPosition.values)
                ChoiceChip(
                  label: Text(position.label),
                  selected: _position == position,
                  onSelected: (_) => setState(() => _position = position),
                  selectedColor: AppColors.accent.withValues(alpha: 0.2),
                  labelStyle: TextStyle(
                    color: _position == position ? AppColors.accent : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          NeonButton(label: 'Save profile', onPressed: () => _save(data)),
        ],
      ),
    );
  }
}
