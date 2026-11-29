import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tripmate/core/theme/app_colors.dart';
import 'package:tripmate/core/utils/trip_helpers.dart';
import 'package:tripmate/models/expense_model.dart';
import 'package:tripmate/models/trip_model.dart';
import 'package:tripmate/services/firestore_service.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({required this.trip, super.key});

  final TripModel trip;

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final FirestoreService _firestore = FirestoreService();
  late Future<List<ExpenseModel>> _expensesFuture;
  bool _saving = false;

  static const List<String> _categories = [
    'Stay',
    'Food',
    'Activities',
    'Shopping',
    'Tickets',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  String? get _userId => FirebaseAuth.instance.currentUser?.uid;

  void _reload() {
    final userId = _userId;
    _expensesFuture = userId == null
        ? Future<List<ExpenseModel>>.value([])
        : _firestore.getExpenses(userId: userId, tripId: widget.trip.id);
  }

  Future<void> _refresh() async {
    setState(_reload);
    await _expensesFuture;
  }

  Future<void> _addExpense() async {
    final userId = _userId;
    if (userId == null || _saving) return;

    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    final notesController = TextEditingController();
    var category = _categories.first;
    var date = widget.trip.startDate;

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add expense'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Expense name',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter an expense name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: '₹ ',
                    ),
                    validator: (value) {
                      final amount = double.tryParse(value?.trim() ?? '');
                      if (amount == null || amount <= 0) {
                        return 'Enter a valid amount';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map(
                          (item) =>
                              DropdownMenuItem(value: item, child: Text(item)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setDialogState(() => category = value);
                    },
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Date'),
                    subtitle: Text(DateFormat('dd MMM yyyy').format(date)),
                    trailing: const Icon(Icons.calendar_month_outlined),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: date,
                        firstDate: widget.trip.startDate.subtract(
                          const Duration(days: 365),
                        ),
                        lastDate: DateTime.now().isAfter(widget.trip.endDate)
                            ? DateTime.now()
                            : widget.trip.endDate.add(
                                const Duration(days: 365),
                              ),
                      );
                      if (picked != null) setDialogState(() => date = picked);
                    },
                  ),
                  TextFormField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (shouldSave != true || !mounted) {
      titleController.dispose();
      amountController.dispose();
      notesController.dispose();
      return;
    }

    setState(() => _saving = true);
    try {
      final expense = ExpenseModel(
        id: '',
        tripId: widget.trip.id,
        userId: userId,
        title: titleController.text.trim(),
        amount: double.parse(amountController.text.trim()),
        category: category,
        date: date,
        notes: notesController.text.trim(),
      );
      await _firestore.saveExpense(userId: userId, expense: expense);
      if (!mounted) return;
      setState(_reload);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Expense saved.')));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save expense: $error')),
        );
      }
    } finally {
      titleController.dispose();
      amountController.dispose();
      notesController.dispose();
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteExpense(ExpenseModel expense) async {
    final userId = _userId;
    if (userId == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('Delete "${expense.title}" from this trip?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _firestore.deleteExpense(
        userId: userId,
        tripId: widget.trip.id,
        expenseId: expense.id,
      );
      if (mounted) setState(_reload);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete expense: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('${widget.trip.title} · Expenses'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saving ? null : _addExpense,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
      body: FutureBuilder<List<ExpenseModel>>(
        future: _expensesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Unable to load expenses: ${snapshot.error}'),
            );
          }
          final expenses = snapshot.data ?? [];
          final total = expenses.fold<double>(
            0,
            (sum, item) => sum + item.amount,
          );
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'TOTAL TRIP SPENDING',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        NumberFormat.currency(
                          locale: 'en_IN',
                          symbol: '₹',
                          decimalDigits: 2,
                        ).format(total),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${expenses.length} recorded ${expenses.length == 1 ? 'expense' : 'expenses'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (expenses.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 70),
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 54,
                          color: AppColors.textSecondary,
                        ),
                        SizedBox(height: 14),
                        Text(
                          'No expenses recorded',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Add your first trip expense to track spending.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  )
                else
                  ...expenses.map(
                    (expense) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      elevation: 0,
                      color: Colors.white,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primaryLight,
                          child: Icon(
                            _categoryIcon(expense.category),
                            color: AppColors.primary,
                          ),
                        ),
                        title: Text(
                          expense.title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${expense.category} · ${TripHelpers.formatDate(expense.date)}${expense.notes.isEmpty ? '' : '\n${expense.notes}'}',
                        ),
                        isThreeLine: expense.notes.isNotEmpty,
                        trailing: SizedBox(
                          width: 112,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                NumberFormat.currency(
                                  locale: 'en_IN',
                                  symbol: '₹',
                                  decimalDigits: 0,
                                ).format(expense.amount),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Delete expense',
                                onPressed: () => _deleteExpense(expense),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  IconData _categoryIcon(String category) => switch (category) {
    'Stay' => Icons.hotel_outlined,
    'Food' => Icons.restaurant_outlined,
    'Activities' => Icons.local_activity_outlined,
    'Shopping' => Icons.shopping_bag_outlined,
    'Tickets' => Icons.confirmation_number_outlined,
    _ => Icons.receipt_long_outlined,
  };
}
