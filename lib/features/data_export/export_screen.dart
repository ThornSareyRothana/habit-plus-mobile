import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'package:habit_tracker_app/core/context_extensions.dart';
import 'package:habit_tracker_app/core/theme/app_theme.dart';
import 'package:habit_tracker_app/core/widgets/action_button.dart';
import 'package:habit_tracker_app/core/widgets/detail.dart';
import 'package:habit_tracker_app/core/widgets/panel.dart';
import 'package:habit_tracker_app/features/data_export/export_service.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});
  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  int format = 0, range = 0;
  final include = [true, false, false];
  double progress = 0;
  Timer? timer;
  Uint8List? result;
  String get filename => 'habit-plus-export.${formats[format].toLowerCase()}';
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void cancel() {
    timer?.cancel();
    setState(() => progress = 0);
  }

  Future<void> prepare() async {
    if (!include.contains(true)) {
      context.message('Choose at least one section to export.');
      return;
    }
    setState(() => progress = .01);
    final task = timer = Timer.periodic(
      const Duration(milliseconds: 70),
      (_) => setState(() => progress = (progress + .045).clamp(0, .96)),
    );
    try {
      final data = await buildExport(context.model, format, range, include);
      await Future<void>.delayed(const Duration(milliseconds: 1550));
      if (!mounted || !task.isActive) return;
      task.cancel();
      setState(() {
        progress = 1;
        result = data;
      });
    } catch (e) {
      if (!mounted || !task.isActive) return;
      cancel();
      context.message('Could not create your export.');
    }
  }
  bool delivering = false;
  Future<void> deliver(bool share) async {
    if (delivering) return;
    setState(() => delivering = true);
    try {
      if (share) {
        final box = context.findRenderObject()! as RenderBox;
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                result!,
                mimeType: [
                  'text/csv',
                  'application/json',
                  'application/pdf',
                ][format],
                name: filename,
              ),
            ],
            fileNameOverrides: [filename],
            sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      } else {
        final path = await FilePicker.platform.saveFile(
          fileName: filename,
          bytes: result!,
        );
        if (mounted && path != null) {
          context.message(
            context.tr('Saved {filename}', {'filename': filename}),
          );
        }
      }
    } catch (e) {
      if (mounted) context.message('Could not open the file dialog.');
    } finally {
      if (mounted) setState(() => delivering = false);
    }
  }

  @override
  Widget build(BuildContext context) =>
      Detail('Export MY Data', progress == 0 ? form() : status());
  Widget form() {
    final s = context.scale;
    const hints = [
      'Open in Excel or Sheets',
      'For developers and other apps',
      'Easy to read and print',
    ];
    Widget caption(String label) => Padding(
      padding: EdgeInsets.symmetric(vertical: 16 * s),
      child: Text(context.tr(label), style: font(16 * s)),
    );
    return ListView(
      padding: EdgeInsets.only(top: 30 * s, bottom: 26),
      children: [
        caption('FORMAT'),
        RadioGroup<int>(
          groupValue: format,
          onChanged: (i) => setState(() => format = i!),
          child: Column(
            children: [
              for (int i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Panel(
                    border: true,
                    radius: 18,
                    child: ListTile(
                      onTap: () => setState(() => format = i),
                      leading: Radio<int>(value: i),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(formats[i], style: font(17, weight: strong)),
                      subtitle: Text(
                        context.tr(hints[i]),
                        style: font(13, color: Colors.black54),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        caption('DATE RANGE'),
        Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      backgroundColor: i == range ? violet : Colors.white,
                      foregroundColor: i == range ? Colors.white : Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => setState(() => range = i),
                    child: FittedBox(child: Text(context.tr(ranges[i]))),
                  ),
                ),
              ),
          ],
        ),
        caption('INCLUDE'),
        Panel(
          border: true,
          child: Column(
            children: [
              for (int i = 0; i < 3; i++) ...[
                if (i > 0) const Divider(),
                ListTile(
                  title: Text(context.tr(sections[i])),
                  trailing: Transform.scale(
                    scale: .76,
                    child: Switch.adaptive(
                      value: include[i],
                      activeTrackColor: violet,
                      onChanged: (v) => setState(() => include[i] = v),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        SizedBox(height: 38 * s),
        ActionButton('Export data', prepare),
      ],
    );
  }

  Widget status() {
    final ready = result != null;
    return LayoutBuilder(
      builder: (_, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              children: [
                Spacer(flex: ready ? 2 : 3),
                CircleAvatar(
                  radius: 44,
                  backgroundColor: const Color(0xffdfdcf6),
                  child: ready
                      ? const Icon(Icons.check, size: 56, color: ink)
                      : const Text('⏳', style: TextStyle(fontSize: 40)),
                ),
                const SizedBox(height: 22),
                Text(
                  context.tr(
                    ready ? 'Your export is ready' : 'Preparing your export',
                  ),
                  style: font(24, weight: bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  context.tr(
                    ready
                        ? 'Save or share your file below.'
                        : 'This usually takes a few seconds',
                  ),
                  style: font(16, color: Colors.black45),
                ),
                const SizedBox(height: 24),
                if (ready)
                  Panel(
                    border: true,
                    child: ListTile(
                      leading: const Icon(
                        Icons.download_outlined,
                        color: violet,
                      ),
                      title: Text(filename),
                      subtitle: Text(
                        '${(result!.length / 1024).toStringAsFixed(1)} KB · ${context.tr(ranges[range])}',
                      ),
                    ),
                  )
                else ...[
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 14,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  const SizedBox(height: 12),
                  Text('${(progress * 100).round()}%'),
                ],
                const Spacer(flex: 2),
                if (ready) ...[
                  if (delivering) const Center(child: CircularProgressIndicator()) else ActionButton('Save to Files', () => deliver(false)),
                  const SizedBox(height: 14),
                  if (!delivering) ActionButton('Share', () => deliver(true), secondary: true),
                  TextButton(
                    onPressed: delivering ? null : () => Navigator.pop(context),
                    child: Text(context.tr('Done')),
                  ),
                ] else
                  ActionButton('Cancel', cancel, secondary: true),
                const SizedBox(height: 38),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
