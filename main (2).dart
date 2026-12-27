import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const currency = '₹';
const ink = Color(0xFF17324D);
const paper = Color(0xFFF2F6F8);
const coin = Color(0xFFF2B134);
const rose = Color(0xFFD9577A);

void main() => runApp(const PiggyApp());

/// Money is stored as whole paise (cents) to avoid rounding errors.
String money(int paise) =>
    '$currency${(paise ~/ 100)}.${(paise % 100).toString().padLeft(2, '0')}';

/// Returns paise, or null if the text is not a positive amount.
int? parseMoney(String text) {
  final t = text.trim();
  if (!RegExp(r'^\d{1,9}(\.\d{0,2})?$').hasMatch(t)) return null;
  final value = (double.parse(t) * 100).round();
  return value > 0 ? value : null;
}

class Jar {
  Jar({required this.name, required this.goal, this.saved = 0});

  final String name;
  final int goal; // 0 means no goal
  int saved;
}

class PiggyApp extends StatelessWidget {
  const PiggyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Piggy Bank',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: ink),
          scaffoldBackgroundColor: paper,
        ),
        home: const Dashboard(),
      );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  // In-memory data: resets when the app restarts.
  final List<Jar> jars = [
    Jar(name: 'General', goal: 0),
    Jar(name: 'Holiday', goal: 2000000),
    Jar(name: 'New phone', goal: 1500000),
  ];

  int get total => jars.fold(0, (sum, j) => sum + j.saved);

  void _toast(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _transfer({required bool adding, Jar? preset}) async {
    final result = await showModalBottomSheet<(Jar, int)>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          TransferSheet(jars: jars, adding: adding, initial: preset),
    );
    if (result == null || !mounted) return;
    final (jar, amount) = result;
    setState(() => jar.saved += adding ? amount : -amount);
    _toast(adding
        ? 'Added ${money(amount)} to ${jar.name}'
        : 'Withdrew ${money(amount)} from ${jar.name}');
  }

  Future<void> _newJar() async {
    final jar = await showModalBottomSheet<Jar>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const NewJarSheet(),
    );
    if (jar == null || !mounted) return;
    setState(() => jars.add(jar));
  }

  Future<void> _deleteJar(Jar jar) async {
    if (jar.saved > 0) {
      _toast('Withdraw the money before deleting this jar');
      return;
    }
    if (jars.length == 1) {
      _toast('Keep at least one jar');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${jar.name}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => jars.remove(jar));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Piggy Bank'), backgroundColor: paper),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newJar,
        icon: const Icon(Icons.add),
        label: const Text('New jar'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                color: ink, borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Total balance',
                    style: TextStyle(color: Colors.white70)),
                FittedBox(
                  child: Text(money(total),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 44,
                          fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: coin, foregroundColor: ink),
                      onPressed: () => _transfer(adding: true),
                      child: const Text('Add Money'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white),
                      onPressed:
                          total == 0 ? null : () => _transfer(adding: false),
                      child: const Text('Withdraw'),
                    ),
                  ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('Your jars', style: Theme.of(context).textTheme.titleLarge),
          const Text('Tap a jar to add money. Hold to delete.'),
          const SizedBox(height: 12),
          GridView.extent(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            maxCrossAxisExtent: 220,
            childAspectRatio: 0.68,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              for (final jar in jars)
                JarTile(
                  jar: jar,
                  onTap: () => _transfer(adding: true, preset: jar),
                  onLongPress: () => _deleteJar(jar),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class JarTile extends StatelessWidget {
  const JarTile(
      {super.key,
      required this.jar,
      required this.onTap,
      required this.onLongPress});

  final Jar jar;
  final VoidCallback onTap, onLongPress;

  @override
  Widget build(BuildContext context) {
    final fill = jar.goal == 0
        ? (jar.saved > 0 ? 0.5 : 0.0)
        : (jar.saved / jar.goal).clamp(0.0, 1.0);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(16),
      child: Column(children: [
        // Jar lid
        Container(
          height: 12,
          width: 72,
          decoration: BoxDecoration(
              color: rose, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(height: 3),
        // Jar body with rising coin level
        Expanded(
          child: Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: ink, width: 2),
              borderRadius: BorderRadius.circular(32),
            ),
            child: Stack(alignment: Alignment.bottomCenter, children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: fill),
                duration: const Duration(milliseconds: 600),
                builder: (_, value, __) => FractionallySizedBox(
                  heightFactor: value,
                  widthFactor: 1,
                  child: const ColoredBox(color: coin),
                ),
              ),
              if (jar.goal > 0)
                Center(
                  child: Text('${(fill * 100).floor()}%',
                      style: const TextStyle(
                          color: ink,
                          fontSize: 24,
                          fontWeight: FontWeight.bold)),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text(jar.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(
          jar.goal == 0
              ? money(jar.saved)
              : '${money(jar.saved)} of ${money(jar.goal)}',
          maxLines: 2,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12),
        ),
      ]),
    );
  }
}

/// Shared padding that keeps sheet content above the keyboard.
class SheetBody extends StatelessWidget {
  const SheetBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );
}

final amountFormatter =
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'));
const decimalKeyboard = TextInputType.numberWithOptions(decimal: true);

class TransferSheet extends StatefulWidget {
  const TransferSheet(
      {super.key, required this.jars, required this.adding, this.initial});

  final List<Jar> jars;
  final bool adding;
  final Jar? initial;

  @override
  State<TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<TransferSheet> {
  final controller = TextEditingController();
  late Jar jar = widget.initial ??
      widget.jars.firstWhere((j) => widget.adding || j.saved > 0);
  String? error;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = parseMoney(controller.text);
    if (amount == null) {
      setState(() => error = 'Enter an amount above zero, like 250 or 99.50');
    } else if (!widget.adding && amount > jar.saved) {
      setState(() => error = 'This jar only has ${money(jar.saved)}');
    } else {
      Navigator.pop(context, (jar, amount));
    }
  }

  @override
  Widget build(BuildContext context) {
    final action = widget.adding ? 'Add Money' : 'Withdraw';
    return SheetBody(children: [
      Text(action, style: Theme.of(context).textTheme.titleLarge),
      DropdownButton<Jar>(
        value: jar,
        isExpanded: true,
        items: [
          for (final j in widget.jars)
            DropdownMenuItem(
                value: j, child: Text('${j.name} (${money(j.saved)})')),
        ],
        onChanged: (j) => setState(() {
          jar = j!;
          error = null;
        }),
      ),
      TextField(
        controller: controller,
        autofocus: true,
        keyboardType: decimalKeyboard,
        inputFormatters: [amountFormatter],
        decoration: InputDecoration(
            labelText: 'Amount', prefixText: currency, errorText: error),
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: 16),
      FilledButton(onPressed: _submit, child: Text(action)),
    ]);
  }
}

class NewJarSheet extends StatefulWidget {
  const NewJarSheet({super.key});

  @override
  State<NewJarSheet> createState() => _NewJarSheetState();
}

class _NewJarSheetState extends State<NewJarSheet> {
  final name = TextEditingController();
  final goal = TextEditingController();
  String? nameError, goalError;

  @override
  void dispose() {
    name.dispose();
    goal.dispose();
    super.dispose();
  }

  void _submit() {
    final target = goal.text.isEmpty ? 0 : parseMoney(goal.text);
    setState(() {
      nameError = name.text.trim().isEmpty ? 'Give your jar a name' : null;
      goalError = target == null ? 'Enter a valid amount or leave empty' : null;
    });
    if (nameError != null || target == null) return;
    Navigator.pop(context, Jar(name: name.text.trim(), goal: target));
  }

  @override
  Widget build(BuildContext context) => SheetBody(children: [
        Text('New jar', style: Theme.of(context).textTheme.titleLarge),
        TextField(
          controller: name,
          autofocus: true,
          decoration:
              InputDecoration(labelText: 'Jar name', errorText: nameError),
        ),
        TextField(
          controller: goal,
          keyboardType: decimalKeyboard,
          inputFormatters: [amountFormatter],
          decoration: InputDecoration(
              labelText: 'Goal (optional)',
              prefixText: currency,
              errorText: goalError),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _submit, child: const Text('Create jar')),
      ]);
}
