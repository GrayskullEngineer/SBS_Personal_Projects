import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/budget_state.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BudgetState>(
      builder: (context, state, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Transactions')),
          body: RefreshIndicator(
            onRefresh: state.syncFromServer,
            child: state.transactions.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 180),
                      Icon(Icons.receipt_long, size: 64),
                      SizedBox(height: 12),
                      Center(child: Text('No transactions yet')),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.transactions.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final transaction = state.transactions[index];
                      return Dismissible(
                        key: ValueKey(transaction.id),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          color: Theme.of(context).colorScheme.errorContainer,
                          child: const Icon(Icons.delete),
                        ),
                        onDismissed: (_) {
                          state.deleteTransaction(transaction.id);
                        },
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Icon(
                              transaction.isExpense
                                  ? Icons.arrow_upward
                                  : Icons.arrow_downward,
                            ),
                          ),
                          title: Text(transaction.title),
                          subtitle: Text(
                            '${transaction.category} · '
                            '${DateFormat.MMMd().format(transaction.occurredAt)}',
                          ),
                          trailing: Text(
                            '${transaction.isExpense ? '-' : '+'}'
                            '${NumberFormat.simpleCurrency().format(transaction.amount)}',
                          ),
                        ),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}
