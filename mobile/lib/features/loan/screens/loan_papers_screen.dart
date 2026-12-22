import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/navigation/app_navigator.dart';
import '../../../core/theme.dart';
import '../../../l10n/app_localizations.dart';
import '../data/bank.dart';
import '../data/ev.dart';
import '../widgets/add_papers.dart';
import '../widgets/loan_widgets.dart';

/// Loan step 3: add photos or PDFs of the papers the picked banks ask for. All optional.
class LoanPapersScreen extends StatefulWidget {
  const LoanPapersScreen({super.key});

  @override
  State<LoanPapersScreen> createState() => _LoanPapersScreenState();
}

class _LoanPapersScreenState extends State<LoanPapersScreen> {
  // Private papers: kept in memory only until the API can store them.
  final _papers = <BankDoc, List<PlatformFile>>{};

  Future<void> _add(BankDoc doc) async {
    final files = await choosePapers(context);
    if (mounted) setState(() => (_papers[doc] ??= []).addAll(files));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final (:ev, :banks) =
        ModalRoute.of(context)!.settings.arguments! as ({Ev ev, List<Bank> banks});
    final docs = {for (final b in banks) ...b.docs};
    return Scaffold(
      appBar: AppBar(title: Text(t.papersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const StepHeader(3),
          Text(t.papersBody, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
          const SizedBox(height: 16),
          for (final doc in docs)
            _PaperCard(
              label: doc.label(t),
              files: _papers[doc] ?? const [],
              onAdd: () => _add(doc),
              onRemove: (file) => setState(() => _papers[doc]!.remove(file)),
            ),
        ],
      ),
      bottomNavigationBar: LoanBottomButton(
        label: t.next,
        onPressed: () =>
            AppNavigator.push(AppRoutes.loanDetails, args: (ev: ev, banks: banks, papers: _papers)),
      ),
    );
  }
}

class _PaperCard extends StatelessWidget {
  const _PaperCard({
    required this.label,
    required this.files,
    required this.onAdd,
    required this.onRemove,
  });
  final String label;
  final List<PlatformFile> files;
  final VoidCallback onAdd;
  final ValueChanged<PlatformFile> onRemove;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              if (files.isNotEmpty) const Icon(Icons.check_circle, color: AppColors.green),
            ],
          ),
          const SizedBox(height: 8),
          for (final file in files)
            Row(
              children: [
                const Icon(Icons.attach_file, size: 20, color: AppColors.muted),
                const SizedBox(width: 6),
                Expanded(child: Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                IconButton(
                  tooltip: t.removeFile,
                  onPressed: () => onRemove(file),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
          OutlinedButton.icon(
            onPressed: onAdd,
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: const Icon(Icons.add, size: 20),
            label: Text(files.isEmpty ? t.addFile : t.addAnother),
          ),
        ],
      ),
    );
  }
}
