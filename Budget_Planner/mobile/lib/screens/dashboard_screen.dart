import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/budget_models.dart';
import '../providers/budget_state.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BudgetState>(
      builder: (context, state, _) {
        final spent = state.transactions
            .where((item) => item.isExpense)
            .fold<double>(0, (total, item) => total + item.amount);
        final available = state.budget.monthlyLimit - spent;
        final progress = state.budget.monthlyLimit == 0
            ? 0.0
            : (spent / state.budget.monthlyLimit).clamp(0.0, 1.0);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Budget Planner'),
            actions: [
              IconButton(
                tooltip: 'Edit budget',
                onPressed: () => _showBudgetDialog(context, state),
                icon: const Icon(Icons.tune),
              ),
            ],
          ),
          body: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: state.syncFromServer,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (state.error != null)
                        _ErrorBanner(
                          message: state.error!,
                          onDismiss: state.clearError,
                        ),
                      Text(
                        'Monthly overview',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 12),
                      Card(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Available to spend',
                                style: Theme.of(context).textTheme.labelLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _money(available),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium,
                              ),
                              const SizedBox(height: 16),
                              LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${_money(spent)} spent of '
                                '${_money(state.budget.monthlyLimit)}',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricCard(
                              label: 'Income',
                              value: _money(state.budget.monthlyIncome),
                              icon: Icons.arrow_downward,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _MetricCard(
                              label: 'Transactions',
                              value: '${state.transactions.length}',
                              icon: Icons.receipt_long,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Recent activity',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      ...state.transactions
                          .take(5)
                          .map(
                            (transaction) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                child: Icon(
                                  transaction.isExpense
                                      ? Icons.arrow_upward
                                      : Icons.arrow_downward,
                                ),
                              ),
                              title: Text(transaction.title),
                              subtitle: Text(transaction.category),
                              trailing: Text(
                                '${transaction.isExpense ? '-' : '+'}'
                                '${_money(transaction.amount)}',
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddTransaction(context, state),
            icon: const Icon(Icons.add),
            label: const Text('Add transaction'),
          ),
        );
      },
    );
  }

  void _showAddTransaction(BuildContext context, BudgetState state) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AddTransactionSheet(state: state),
    );
  }

  void _showBudgetDialog(BuildContext context, BudgetState state) {
    showDialog<void>(
      context: context,
      builder: (_) => BudgetDialog(state: state),
    );
  }

  String _money(double value) => NumberFormat.simpleCurrency().format(value);
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(height: 10),
            Text(label),
            Text(value, style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: const Icon(Icons.cloud_off),
        title: const Text('Local mode is active'),
        subtitle: Text(message),
        trailing: IconButton(
          icon: const Icon(Icons.close),
          onPressed: onDismiss,
        ),
      ),
    );
  }
}

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({super.key, required this.state});

  final BudgetState state;

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  String _category = 'Food';
  bool _isExpense = true;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Add transaction',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Expense')),
                ButtonSegment(value: false, label: Text('Income')),
              ],
              selected: {_isExpense},
              onSelectionChanged: (values) {
                setState(() => _isExpense = values.first);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a title'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: r'$ ',
              ),
              validator: (value) {
                final amount = double.tryParse(value ?? '');
                return amount == null || amount <= 0
                    ? 'Enter a valid amount'
                    : null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items:
                  const [
                    'Food',
                    'Housing',
                    'Transport',
                    'Health',
                    'Entertainment',
                    'Income',
                  ].map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
              onChanged: (value) => setState(() => _category = value ?? 'Food'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _submit,
              child: const Text('Save transaction'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final transaction = TransactionData(
      id: const Uuid().v4(),
      title: _titleController.text.trim(),
      amount: double.parse(_amountController.text),
      category: _isExpense ? _category : 'Income',
      isExpense: _isExpense,
      occurredAt: DateTime.now(),
    );
    await widget.state.addTransaction(transaction);
    if (mounted) {
      Navigator.pop(context);
    }
  }
}

class BudgetDialog extends StatefulWidget {
  const BudgetDialog({super.key, required this.state});

  final BudgetState state;

  @override
  State<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<BudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _incomeController;
  late final TextEditingController _limitController;

  @override
  void initState() {
    super.initState();
    _incomeController = TextEditingController(
      text: widget.state.budget.monthlyIncome.toStringAsFixed(0),
    );
    _limitController = TextEditingController(
      text: widget.state.budget.monthlyLimit.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit monthly budget'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _incomeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Monthly income'),
              validator: _validateAmount,
            ),
            TextFormField(
              controller: _limitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Spending limit'),
              validator: _validateAmount,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }

  String? _validateAmount(String? value) {
    final amount = double.tryParse(value ?? '');
    return amount == null || amount < 0 ? 'Enter a valid amount' : null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    await widget.state.updateBudget(
      BudgetData(
        monthlyIncome: double.parse(_incomeController.text),
        monthlyLimit: double.parse(_limitController.text),
        categoryLimits: widget.state.budget.categoryLimits,
      ),
    );
    if (mounted) {
      Navigator.pop(context);
    }
  }
}
