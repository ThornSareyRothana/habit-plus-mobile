import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/avatar.dart';
import 'package:habit_tracker_app/features/settings/profile_photo.dart';

Future<void> showEditProfile(BuildContext context) {
  final tracker = context.model;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (_) =>
        EditProfileSheet(name: tracker.displayName, photo: tracker.avatar),
  );
}

class EditProfileSheet extends StatefulWidget {
  const EditProfileSheet({super.key, required this.name, required this.photo});
  final String name;
  final Uint8List? photo;
  @override
  State<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<EditProfileSheet> {
  final form = GlobalKey<FormState>();
  late String name = widget.name;
  late Uint8List? photo = widget.photo;
  bool busy = false;
  String? error;

  Future<void> choosePhoto() async {
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final preview = await pickProfilePhoto();
      if (mounted && preview != null) setState(() => photo = preview);
    } catch (_) {
      if (mounted) {
        setState(() => error = 'Could not open this photo. Try another image.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final m = context.model;
      if (!await context.saveChange(() => m.saveProfile(name, photo))) {
        if (mounted) {
          setState(() {
            busy = false;
            error = 'Could not save changes. Please try again.';
          });
        }
        return;
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          error = 'Could not save changes. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.tr('Edit profile'), style: font(23, weight: bold)),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: busy ? null : choosePhoto,
                child: Avatar(104, photo: photo),
              ),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: busy ? null : choosePhoto,
                    icon: const Icon(Icons.photo_library_outlined, size: 20),
                    label: Text(context.tr('Change photo')),
                  ),
                  if (photo != null)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              photo = null;
                              error = null;
                            }),
                      child: Text(context.tr('Reset photo')),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: widget.name,
                onChanged: (value) => name = value,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                maxLength: 50,
                enabled: !busy,
                onFieldSubmitted: (_) => save(),
                validator: (value) => value == null || value.trim().isEmpty
                    ? context.tr('Enter your name')
                    : null,
                decoration: InputDecoration(
                  labelText: context.tr('Name'),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  counterText: '',
                ),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    context.tr(error!),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 50),
                        side: BorderSide(color: primary),
                      ),
                      child: Text(context.tr('Cancel')),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 50),
                      ),
                      child: busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(context.tr('Save')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
