import 'package:flutter/material.dart';

class QuizPage extends StatefulWidget {
  const QuizPage({super.key, required this.title});

  final String title;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizQuestion {
  const _QuizQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
  });

  final String prompt;
  final List<String> options;
  final int correctIndex;
}

class _QuizPageState extends State<QuizPage> {
  static const List<_QuizQuestion> _questions = <_QuizQuestion>[
    _QuizQuestion(
      prompt: 'What is the atomic number of Oxygen?',
      options: <String>['6', '8', '10', '12'],
      correctIndex: 1,
    ),
    _QuizQuestion(
      prompt: 'Which bond stores the highest potential energy?',
      options: <String>[
        'Single bond',
        'Ionic interaction',
        'Triple bond',
        'Hydrogen bond',
      ],
      correctIndex: 2,
    ),
    _QuizQuestion(
      prompt: 'In SN1 reactions, the rate depends on:',
      options: <String>[
        'Substrate concentration only',
        'Nucleophile concentration only',
        'Temperature only',
        'Catalyst concentration only',
      ],
      correctIndex: 0,
    ),
  ];

  int _questionIndex = 0;
  int? _selectedIndex;
  int _score = 0;
  bool _completed = false;

  void _submitAnswer() {
    if (_selectedIndex == null) {
      return;
    }

    final current = _questions[_questionIndex];
    if (_selectedIndex == current.correctIndex) {
      _score += 1;
    }

    if (_questionIndex == _questions.length - 1) {
      setState(() {
        _completed = true;
      });
      return;
    }

    setState(() {
      _questionIndex += 1;
      _selectedIndex = null;
    });
  }

  void _restart() {
    setState(() {
      _questionIndex = 0;
      _selectedIndex = null;
      _score = 0;
      _completed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = _questions[_questionIndex];

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (_completed)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quiz completed',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Your score: $_score / ${_questions.length}'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _restart,
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              )
            else ...[
              Text(
                'Question ${_questionIndex + 1} of ${_questions.length}',
                style: const TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                current.prompt,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              ...List<Widget>.generate(current.options.length, (index) {
                final selected = _selectedIndex == index;
                return Card(
                  elevation: 0,
                  color: selected
                      ? const Color(0xFF0A9D46).withValues(alpha: 0.12)
                      : Colors.white,
                  child: ListTile(
                    onTap: () {
                      setState(() {
                        _selectedIndex = index;
                      });
                    },
                    leading: Icon(
                      selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: selected
                          ? const Color(0xFF0A9D46)
                          : Colors.black45,
                    ),
                    title: Text(current.options[index]),
                  ),
                );
              }),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selectedIndex == null ? null : _submitAnswer,
                  child: Text(
                    _questionIndex == _questions.length - 1
                        ? 'Submit quiz'
                        : 'Next question',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
