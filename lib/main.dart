import 'package:flutter/material.dart';

void main() => runApp(const CalculatorApp());

// The colours of the app: deep brown with dusty pink.
const backgroundColor = Color(0xFF1C1113);
const numberColor = Color(0xFF33211F);
const toolColor = Color(0xFF55393A);
const pink = Color(0xFFE2B7B2);
const cream = Color(0xFFFDF1EC);

/// The brain of the app. It does the maths and knows nothing about the screen.
class Calculator {
  String display = '0';
  String expression = '';
  final List<String> history = [];

  double? _first; // the number before the sign
  String? _operator; // + − × ÷
  bool _replaceNext = false; // the next digit starts a new number
  bool _hasSecond = false; // a number was entered after the sign
  bool _hasError = false;

  void press(String key) {
    if (key == 'C' || _hasError) clear();

    switch (key) {
      case 'C':
        break;
      case '⌫':
        _deleteLast();
      case '.':
        _addDot();
      case '±':
        _changeSign();
      case '%':
        _percent();
      case '=':
        if (_operator != null && _hasSecond) _calculate();
      case '+' || '−' || '×' || '÷':
        _setOperator(key);
      default:
        _addDigit(key);
    }
  }

  void clear() {
    display = '0';
    expression = '';
    _first = null;
    _operator = null;
    _replaceNext = false;
    _hasSecond = false;
    _hasError = false;
  }

  void _addDigit(String digit) {
    _clearOldExpression();
    if (_replaceNext || display == '0') {
      display = digit;
    } else if (display.length < 12) {
      display += digit;
    }
    _replaceNext = false;
    _hasSecond = true;
  }

  void _addDot() {
    _clearOldExpression();
    if (_replaceNext) {
      display = '0.';
    } else if (!display.contains('.')) {
      display += '.';
    }
    _replaceNext = false;
    _hasSecond = true;
  }

  /// After an answer, typing a new number removes the old sum from the top.
  void _clearOldExpression() {
    if (_operator == null) expression = '';
  }

  void _deleteLast() {
    if (_replaceNext) return;
    display = display.substring(0, display.length - 1);
    if (display.isEmpty || display == '-') display = '0';
  }

  void _changeSign() {
    if (double.parse(display) == 0) return;
    display = display.startsWith('-') ? display.substring(1) : '-$display';
    _hasSecond = true;
  }

  void _percent() {
    display = _format(double.parse(display) / 100);
    _replaceNext = true;
    _hasSecond = true;
  }

  void _setOperator(String operator) {
    // Pressing 5 + 3 + works out 5 + 3 first.
    if (_operator != null && _hasSecond) _calculate();
    if (_hasError) return;

    _first = double.parse(display);
    _operator = operator;
    expression = '${_format(_first!)} $operator';
    _replaceNext = true;
    _hasSecond = false;
  }

  void _calculate() {
    final a = _first!;
    final b = double.parse(display);

    if (_operator == '÷' && b == 0) {
      _showError('Cannot divide by zero');
      return;
    }

    final result = switch (_operator) {
      '+' => a + b,
      '−' => a - b,
      '×' => a * b,
      _ => a / b,
    };

    if (!result.isFinite) {
      _showError('Number too big');
      return;
    }

    expression = '${_format(a)} $_operator ${_format(b)} =';
    display = _format(result);
    history.insert(0, '$expression $display');
    _first = null;
    _operator = null;
    _replaceNext = true;
    _hasSecond = false;
  }

  void _showError(String message) {
    display = message;
    expression = '';
    _hasError = true;
  }

  /// Shows 8 instead of 8.0, and 0.3 instead of 0.30000000000000004.
  String _format(double value) {
    if (value == 0) return '0';
    if (value == value.roundToDouble() && value.abs() < 1e15) {
      return value.toStringAsFixed(0);
    }
    return double.parse(value.toStringAsPrecision(10)).toString();
  }
}

/// The whole app, always in a dark theme.
class CalculatorApp extends StatelessWidget {
  const CalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Calculator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: pink,
          brightness: Brightness.dark,
        ),
      ),
      home: const CalculatorPage(),
    );
  }
}

/// The screen: the answer at the top and the buttons below.
class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _calculator = Calculator();

  static const _rows = [
    ['C', '⌫', '%', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['±', '0', '.', '='],
  ];

  void _showHistory() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: numberColor,
      showDragHandle: true,
      builder: (context) => _calculator.history.isEmpty
          ? const SizedBox(
              height: 160,
              child: Center(child: Text('No calculations yet')),
            )
          : ListView(
              children: [
                for (final line in _calculator.history)
                  ListTile(title: Text(line, textAlign: TextAlign.right)),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: pink,
        title: const Text('Calculator'),
        actions: [
          IconButton(
            tooltip: 'History',
            icon: const Icon(Icons.history),
            onPressed: _showHistory,
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            // Keeps the calculator a nice size on tablets and computers.
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Expanded(flex: 2, child: _buildDisplay()),
                  for (final row in _rows)
                    Expanded(
                      child: Row(
                        children: [
                          for (final key in row)
                            Expanded(
                              child: CalculatorButton(
                                label: key,
                                onPressed: () =>
                                    setState(() => _calculator.press(key)),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDisplay() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      alignment: Alignment.bottomRight,
      // FittedBox makes long numbers smaller so they always fit.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.bottomRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _calculator.expression,
              style: const TextStyle(fontSize: 22, color: pink),
            ),
            Text(
              _calculator.display,
              style: const TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w300,
                color: cream,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One rounded button. The same class is used for all 20 keys.
class CalculatorButton extends StatelessWidget {
  const CalculatorButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (background, textColor) = switch (label) {
      '=' => (cream, backgroundColor),
      '÷' || '×' || '−' || '+' => (pink, backgroundColor),
      'C' || '⌫' || '%' => (toolColor, cream),
      _ => (numberColor, cream),
    };

    return Padding(
      padding: const EdgeInsets.all(5),
      child: SizedBox.expand(
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: background,
            foregroundColor: textColor,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(26),
            ),
          ),
          child: label == '⌫'
              ? const Icon(Icons.backspace_outlined, semanticLabel: 'Delete')
              : Text(label, style: const TextStyle(fontSize: 26)),
        ),
      ),
    );
  }
}
