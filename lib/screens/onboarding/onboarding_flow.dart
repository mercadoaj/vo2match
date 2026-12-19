import 'dart:typed_data';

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

class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({super.key, required this.appState});

  final AppState appState;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  final _page = PageController();
  final _name = TextEditingController();
  final _bio = TextEditingController();
  final _vo2 = TextEditingController();
  final _easyPace = TextEditingController();
  final _race = TextEditingController();

  DateTime? _birthDate;
  DateTime? _raceDate;
  bool _ageConfirmed = false;
  String? _gender;
  String _showMe = DiscoverShowMe.everyone;
  String? _lookingFor;
  final Set<String> _sports = {};
  final List<String> _photos = [];
  bool _saving = false;
  bool _uploadingPhoto = false;
  Uint8List? _pendingUploadBytes;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    final me = widget.appState.me;
    if (me != null) {
      _name.text = me.displayName;
      _bio.text = me.bio;
      _sports.addAll(me.sports);
      _photos.addAll(me.photoUrls);
      _birthDate = me.birthDate.year == 2000 && me.displayName.isEmpty
          ? null
          : me.birthDate;
      _gender = me.gender;
      _showMe = DiscoverShowMe.normalize(me.showMe);
      if (me.vo2max != null) _vo2.text = me.vo2max!.toString();
      _easyPace.text = me.easyPace ?? '';
      _lookingFor = me.lookingFor;
      _race.text = me.raceName ?? '';
      _raceDate = me.raceDate;
    }
  }

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    _bio.dispose();
    _vo2.dispose();
    _easyPace.dispose();
    _race.dispose();
    super.dispose();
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
        // Avoid EXIF/permission side-paths that can fail the pick on Android.
        requestFullMetadata: false,
      );
    } catch (e) {
      if (!mounted) return;
      _toast(
        'Could not open your gallery ($e). '
        'Allow Photos / Storage permission, or skip for now.',
      );
      return;
    }
    if (file == null) return;

    late final Uint8List bytes;
    try {
      bytes = Uint8List.fromList(await file.readAsBytes());
    } catch (e) {
      if (!mounted) return;
      _toast('Could not read that photo ($e). Try another image.');
      return;
    }
    if (bytes.isEmpty) {
      _toast('Selected image was empty.');
      return;
    }

    setState(() {
      _uploadingPhoto = true;
      _pendingUploadBytes = bytes;
    });
    try {
      final url = await widget.appState.profiles.uploadPhoto(
        userId: uid,
        bytes: bytes,
        contentType: file.mimeType,
        fileName: file.name,
      );
      if (!mounted) return;
      setState(() => _photos.add(url));
    } catch (e) {
      if (!mounted) return;
      _toast('$e');
    } finally {
      if (mounted) {
        setState(() {
          _uploadingPhoto = false;
          _pendingUploadBytes = null;
        });
      }
    }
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
      firstDate: now,
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) setState(() => _raceDate = picked);
  }

  bool _validateStep(int step) {
    switch (step) {
      case 0:
        if (!_ageConfirmed || _birthDate == null) {
          _toast('Confirm you are 18+ and set your birth date.');
          return false;
        }
        if (_name.text.trim().isEmpty) {
          _toast('Add a display name.');
          return false;
        }
        return true;
      case 1:
        if (_sports.isEmpty) {
          _toast('Select at least one sport chip.');
          return false;
        }
        return true;
      case 2:
        // Photos optional for MVP — Storage / gallery may fail on device.
        if (_uploadingPhoto) {
          _toast('Wait for the photo upload to finish.');
          return false;
        }
        return true;
      default:
        return true;
    }
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _finish() async {
    if (!_validateStep(0) || !_validateStep(1) || !_validateStep(2)) return;
    if (_uploadingPhoto) {
      _toast('Wait for the photo upload to finish.');
      return;
    }
    setState(() => _saving = true);
    try {
      final draft = AthleteProfile(
        id: widget.appState.userId ?? 'demo-self',
        displayName: _name.text.trim(),
        birthDate: _birthDate!,
        gender: _gender,
        bio: _bio.text.trim(),
        city: 'Cebu City',
        sports: _sports.toList()..sort(),
        vo2max: double.tryParse(_vo2.text.trim()),
        easyPace:
            _easyPace.text.trim().isEmpty ? null : _easyPace.text.trim(),
        lookingFor: _lookingFor,
        raceName: _race.text.trim().isEmpty ? null : _race.text.trim(),
        raceDate: _raceDate,
        photoUrls: List.of(_photos),
        showMe: _showMe,
        onboardingComplete: true,
      );
      await widget.appState.completeOnboarding(draft);
    } catch (e) {
      if (!mounted) return;
      _toast('$e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _next() {
    if (!_validateStep(_step)) return;
    if (_step < 3) {
      setState(() => _step += 1);
      _page.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('PROFILE & SPORTS'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                '${_step + 1} / 4',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Vo2Colors.heart,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(
            value: (_step + 1) / 4,
            color: Vo2Colors.heart,
            backgroundColor: Vo2Colors.creamDeep,
          ),
          Expanded(
            child: PageView(
              controller: _page,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _basicsPage(),
                _sportsPage(),
                _photosPage(),
                _extrasPage(),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                children: [
                  if (_step > 0)
                    OutlinedButton(
                      onPressed: (_saving || _uploadingPhoto)
                          ? null
                          : () {
                              setState(() => _step -= 1);
                              _page.previousPage(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOut,
                              );
                            },
                      child: const Text('Back'),
                    ),
                  const Spacer(),
                  if (_step == 2) ...[
                    TextButton(
                      onPressed: (_saving || _uploadingPhoto)
                          ? null
                          : () {
                              // Explicit skip — photos remain optional on Continue too.
                              _next();
                            },
                      child: const Text('Skip'),
                    ),
                    const SizedBox(width: 8),
                  ],
                  FilledButton(
                    onPressed: (_saving || _uploadingPhoto) ? null : _next,
                    child: Text(
                      _step == 3
                          ? (_saving ? 'Saving…' : 'Enter Discover')
                          : 'Continue',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _basicsPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('About you', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Athletes 18+ only. Cebu City launch.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Vo2Colors.inkSoft,
              ),
        ),
        const SizedBox(height: 16),
        CheckboxListTile(
          value: _ageConfirmed,
          onChanged: (v) => setState(() => _ageConfirmed = v ?? false),
          title: const Text('I confirm I am 18 or older'),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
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
        const SizedBox(height: 8),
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
          maxLines: 3,
          maxLength: 280,
          decoration: const InputDecoration(
            labelText: 'Short bio',
            hintText: 'What you train for, when you usually go…',
          ),
        ),
      ],
    );
  }

  Widget _sportsPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'PRIMARY SPORTS',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Select up to $kMaxSports sports so partners can find you. Chips show on Discover and Me.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Vo2Colors.inkSoft,
              ),
        ),
        const SizedBox(height: 16),
        SportChipPicker(
          selected: _sports,
          onChanged: (next) => setState(() {
            _sports
              ..clear()
              ..addAll(next);
          }),
        ),
        const SizedBox(height: 20),
        Text(
          '${_sports.length} / $kMaxSports',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Vo2Colors.heart,
                fontWeight: FontWeight.w700,
              ),
        ),
        if (_sports.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Preview on your card', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SportChipDisplay(sports: _sports.toList()..sort()),
        ],
      ],
    );
  }

  Widget _photosPage() {
    final canAddMore = _photos.length < 5;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Photos', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Add up to 5 photos (optional). First photo is your Discover cover. '
          'If the gallery or upload fails, tap Skip to continue.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Vo2Colors.inkSoft,
              ),
        ),
        if (_uploadingPhoto) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(
            color: Vo2Colors.heart,
            backgroundColor: Vo2Colors.creamDeep,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Uploading photo…',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Vo2Colors.heart,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        AbsorbPointer(
          absorbing: _uploadingPhoto,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _photos.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        _photos[i],
                        width: 100,
                        height: 130,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 100,
                          height: 130,
                          color: Vo2Colors.creamDeep,
                          alignment: Alignment.center,
                          child: const Icon(Icons.broken_image_outlined),
                        ),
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
                  ],
                ),
              if (_uploadingPhoto && _pendingUploadBytes != null)
                _UploadingThumb(bytes: _pendingUploadBytes!),
              if (canAddMore && !_uploadingPhoto)
                InkWell(
                  onTap: _pickPhoto,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 100,
                    height: 130,
                    decoration: BoxDecoration(
                      color: Vo2Colors.creamDeep,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Vo2Colors.line),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined),
                        SizedBox(height: 6),
                        Text('Add'),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (!_uploadingPhoto && _photos.isEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'No photos yet — tap Skip or Continue to finish setup.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Vo2Colors.inkSoft,
                ),
          ),
        ],
      ],
    );
  }

  Widget _extrasPage() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Discover preferences', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Choose who appears in your swipe deck. You can change this anytime on Me.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Vo2Colors.inkSoft,
              ),
        ),
        const SizedBox(height: 16),
        ShowMePicker(
          value: _showMe,
          onChanged: (v) => setState(() => _showMe = v),
        ),
        const SizedBox(height: 28),
        Text('VO₂max', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          'Optional self-reported VO₂max, easy pace, and what you’re looking for. No Telemetry — just VO₂max.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Vo2Colors.inkSoft,
              ),
        ),
        const SizedBox(height: 16),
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
          trailing: const Icon(Icons.event_outlined),
          onTap: _pickRaceDate,
        ),
        const SizedBox(height: 12),
        Text('City', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: Vo2Colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Vo2Colors.line),
          ),
          child: const Row(
            children: [
              Icon(Icons.location_on_outlined, color: Vo2Colors.heart),
              SizedBox(width: 8),
              Text('Cebu City'),
            ],
          ),
        ),
      ],
    );
  }
}

class _UploadingThumb extends StatelessWidget {
  const _UploadingThumb({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 100,
        height: 130,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.memory(bytes, fit: BoxFit.cover),
            const ColoredBox(color: Color(0x99000000)),
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Uploading',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
