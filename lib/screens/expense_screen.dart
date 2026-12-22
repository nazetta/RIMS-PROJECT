import 'package:material_ui/material_ui.dart';

import '../core/dummy_data.dart';

class ExpenseScreen extends StatelessWidget {
  const ExpenseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final expenses = DummyData.expenses;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () {
                // TODO (Keweil): Trigger Google Sheets API export (FR-07)
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Exported to Google Sheets (UI Preview)'),
                  ),
                );
              },
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Export to Google Sheets'),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: expenses.length,
            itemBuilder: (context, index) {
              final exp = expenses[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: Text(
                    exp['supplier'],
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text('${exp['date']}\n${exp['items']}'),
                  isThreeLine: true,
                  trailing: Text(
                    'RM ${(exp['total'] as double).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
