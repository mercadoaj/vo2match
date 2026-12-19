import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../data/sports.dart';
import '../../models/discover_show_me.dart';
import '../../models/profile.dart';
import '../../state/app_state.dart';
import '../../widgets/show_me_picker.dart';
import '../../widgets/sport_chips.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, required this.appState});

  final AppState appState;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _vo2;
  late final TextEditingController _easyPace;
  late final TextEditingController _race;
  late final TextEditingController _city;

  DateTime? _birthDate;
  DateTime? _raceDate;
  String? _gender;
  String? _lookingFor;
  late String _showMe;
  late final Set<String> _sports;
  late final List<String> _photos;
  bool _saving = false;
  bool _uploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    final me = widget.appState.me!;
    _name = TextEditingController(text: me.displayName);
    _bio = TextEditingController(text: me.bio);
    _vo2 = TextEditingController(
      text: me.vo2max == null ? '' : me.vo2max!.toString(),
    );
    _easyPace = TextEditingController(text: me.easyPace ?? '');
    _race = TextEditingController(text: me.raceName ?? '');
    _city = TextEditingController(text: me.city);
    _birthDate = me.birthDate;
    _raceDate = me.raceDate;
    _gender = me.gender;
    _lookingFor = me.lookingFor;
    _showMe = DiscoverShowMe.normalize(me.showMe);
    _sports = {...me.sports};
    _photos = [...me.photoUrls];
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _vo2.dispose();
    _easyPace.dispose();
    _race.dispose();
    _city.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final eighteen = DateTime(now.year - 18, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? eighteen,
      firstDate: DateTime(now.year - 80),
      lastDate: eighteen,
      helpText: 'Birth date (18+)',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _pickRaceDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _raceDate ?? now.add(const Duration(days: 30)),
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _raceDate = picked);
  }

  Future<void> _pickPhoto() async {
    if (_uploadingPhoto) return;
    if (_photos.length >= 5) {
      _toast('Max 5 photos.');
      return;
    }
    final uid = widget.appState.userId;
    if (uid == null) {
      _toast('Sign in again, then retry adding a photo.');
      return;
    }

    XFile? file;
    try {
      final picker = ImagePicker();
      file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
    } catch (e) {
      if (!mounted) return;
      _toast('Could not open your gallery ($e).');
      return;
    }
    if (file == null) return;

    setState(() => _uploadingPhoto = true);
    try {
      final bytes = await file.readAsBytes();
      final url = await widget.appState.profiles.uploadPhoto(
        userId: uid,
        bytes: Uint8List.fromList(bytes),
        contentType: file.mimeType,
        fileName: file.name,
      );
      if (!mounted) return;
      setState(() => _photos.add(url));
    } catch (e) {
      if (!mounted) return;
      _toast('$e');
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      _toast('Add a display name.');
      return;
    }
    if (_birthDate == null) {
      _toast('Set your birth date.');
      return;
    }
    if (_sports.isEmpty) {
      _toast('Select at least one sport chip.');
      return;
    }
    if (_sports.length > kMaxSports) {
      _toast('Pick at most $kMaxSports sports.');
      return;
    }
    if (_photos.length > 5) {
      _toast('Max 5 photos.');
      return;
    }

    final vo2Raw = _vo2.text.trim();
    final vo2 = vo2Raw.isEmpty ? null : double.tryParse(vo2Raw);
    if (vo2Raw.isNotEmpty && vo2 == null) {
      _toast('VO₂max must be a number.');
      return;
    }

    setState(() => _saving = true);
    try {
      final draft = AthleteProfile(
        id: widget.appState.userId ?? 'demo-self',
        displayName: name,
        birthDate: _birthDate!,
        gender: _gender,
        bio: _bio.text.trim(),
        city: _city.text.trim().isEmpty ? 'Cebu City' : _city.text.trim(),
        sports: _sports.toList()..sort(),
        vo2max: vo2,
        easyPace:
            _easyPace.text.trim().isEmpty ? null : _easyPace.text.trim(),
        lookingFor: _lookingFor,
        raceName: _race.text.trim().isEmpty ? null : _race.text.trim(),
        raceDate: _raceDate,
        photoUrls: List.of(_photos),
        showMe: _showMe,
        onboardingComplete: true,
      );
      await widget.appState.updateMe(draft);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        actions: [
          TextButton(
            onPressed: _saving || _uploadingPhoto ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text('Basics', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Display name'),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Birth date'),
            subtitle: Text(
              _birthDate == null
                  ? 'Required · enforces 18+'
                  : DateFormat.yMMMd().format(_birthDate!),
            ),
            trailing: const Icon(Icons.calendar_today_outlined),
            onTap: _pickBirthDate,
          ),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _gender,
            decoration: const InputDecoration(labelText: 'Gender (optional)'),
            items: const [
              DropdownMenuItem(value: 'female', child: Text('Female')),
              DropdownMenuItem(value: 'male', child: Text('Male')),
              DropdownMenuItem(value: 'nonbinary', child: Text('Non-binary')),
              DropdownMenuItem(
                value: 'prefer_not',
                child: Text('Prefer not to say'),
              ),
            ],
            onChanged: (v) => setState(() => _gender = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bio,
            maxLines: 4,
            maxLength: 280,
            decoration: const InputDecoration(
              labelText: 'Short bio',
              hintText: 'What you train for, when you usually go…',
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _city,
            decoration: const InputDecoration(labelText: 'City'),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 24),
          ShowMePicker(
            value: _showMe,
            onChanged: (next) => setState(() => _showMe = next),
          ),
          const SizedBox(height: 24),
          Text('Sports', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Tap chips to add or remove. These show on Discover and Me.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Vo2Colors.inkSoft,
                ),
          ),
          const SizedBox(height: 12),
          SportChipPicker(
            selected: _sports,
            onChanged: (next) => setState(() {
              _sports
                ..clear()
                ..addAll(next);
            }),
          ),
          const SizedBox(height: 24),
          Text('Photos', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Up to 5. First photo is your Discover cover.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Vo2Colors.inkSoft,
                ),
          ),
          const SizedBox(height: 12),
          if (_uploadingPhoto)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(color: Vo2Colors.heart),
            ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _photos.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: _photos[i],
                        width: 100,
                        height: 130,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton.filled(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(32, 32),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () => setState(() => _photos.removeAt(i)),
                        icon: const Icon(Icons.close, size: 16),
                      ),
                    ),
                    if (i == 0)
                      Positioned(
                        left: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Vo2Colors.heart,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Cover',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              if (_photos.length < 5)
                InkWell(
                  onTap: _uploadingPhoto ? null : _pickPhoto,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 100,
                    height: 130,
                    decoration: BoxDecoration(
                      color: Vo2Colors.creamDeep,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Vo2Colors.line),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_a_photo_outlined,
                          color: _uploadingPhoto
                              ? Vo2Colors.inkSoft
                              : Vo2Colors.ink,
                        ),
                        const SizedBox(height: 6),
                        Text(_uploadingPhoto ? '…' : 'Add'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Text('VO₂max', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Self-reported VO₂max only — no Telemetry label.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Vo2Colors.inkSoft,
                ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _vo2,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Estimated VO₂max (optional)',
              hintText: 'e.g. 48.5',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _easyPace,
            decoration: const InputDecoration(
              labelText: 'Easy pace (optional)',
              hintText: 'e.g. 5:20 /km',
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _lookingFor ?? '',
            decoration: const InputDecoration(labelText: 'Looking for'),
            items: [
              const DropdownMenuItem(value: '', child: Text('Not set')),
              for (final o in kLookingForOptions)
                DropdownMenuItem(value: o, child: Text(o)),
            ],
            onChanged: (v) => setState(
              () => _lookingFor = (v == null || v.isEmpty) ? null : v,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _race,
            decoration: const InputDecoration(
              labelText: 'Upcoming race / event (optional)',
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Race date'),
            subtitle: Text(
              _raceDate == null
                  ? 'Optional'
                  : DateFormat.yMMMd().format(_raceDate!),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_raceDate != null)
                  IconButton(
                    tooltip: 'Clear',
                    onPressed: () => setState(() => _raceDate = null),
                    icon: const Icon(Icons.clear),
                  ),
                const Icon(Icons.event_outlined),
              ],
            ),
            onTap: _pickRaceDate,
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving || _uploadingPhoto ? null : _save,
            child: Text(_saving ? 'Saving…' : 'Save changes'),
          ),
        ],
      ),
    );
  }
}
