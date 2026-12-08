import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:leancode_lint/src/lints/avoid_empty_semantics_label.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import '../assert_ranges.dart';
import '../mock_libraries.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidEmptySemanticsLabelTest);
  });
}

@reflectiveTest
class AvoidEmptySemanticsLabelTest() extends AnalysisRuleTest with MockFlutter {
  @override
  void setUp() {
    rule = AvoidEmptySemanticsLabel();

    super.setUp();
  }

  Future<void> test_text_and_icon_empty_label_flagged() async {
    await assertDiagnosticsInRanges(
      '''
import 'package:flutter/widgets.dart';

Widget test(IconData icon) => Column(
  children: [
    Text('Sale', semanticsLabel: /*[0*/''/*0]*/),
    Icon(icon, semanticLabel: /*[1*/""/*1]*/),
  ],
);
''',
      messageContainsAll: [
        ['An empty label'],
        ['An empty label'],
      ],
    );
  }

  Future<void> test_custom_widget_empty_label_flagged() async {
    await assertDiagnosticsInRanges('''
class AppImage {
  const AppImage(String path, {String? semanticLabel});
}

final image = AppImage('logo.png', semanticLabel: [!''!]);
''');
  }

  Future<void> test_whitespace_and_adjacent_strings_flagged() async {
    await assertDiagnosticsInRanges('''
import 'package:flutter/widgets.dart';

Widget test() => Column(
  children: [
    Text('', semanticsLabel: /*[0*/' '/*0]*/),
    Text('', semanticsLabel: /*[1*/'' ''/*1]*/),
  ],
);
''');
  }

  Future<void> test_empty_tooltip_flagged() async {
    await assertDiagnosticsInRanges('''
import 'package:flutter/material.dart';

class PopupMenuButton extends StatelessWidget {
  const PopupMenuButton({super.key, Widget? icon, Widget? child, String? tooltip});
}

Widget test(bool hovered, String close) => Column(
  children: [
    PopupMenuButton(icon: Icon(Icons.book), tooltip: /*[0*/''/*0]*/),
    IconButton(
      onPressed: () {},
      tooltip: hovered ? close : /*[1*/''/*1]*/,
      icon: Icon(Icons.book),
    ),
    PopupMenuButton(tooltip: /*[2*/''/*2]*/),
    PopupMenuButton(
      child: (Icon(Icons.book, semanticLabel: /*[3*/''/*3]*/)),
      tooltip: /*[4*/''/*4]*/,
    ),
  ],
);
''');
  }

  Future<void> test_empty_tooltip_next_to_content_ignored() async {
    await assertNoDiagnostics('''
import 'package:flutter/material.dart';

class PopupMenuButton extends StatelessWidget {
  const PopupMenuButton({super.key, Widget? icon, Widget? child, String? tooltip});
}

Widget test(String sort, String close, Widget avatar) => Column(
  children: [
    PopupMenuButton(child: Text(sort), tooltip: ''),
    PopupMenuButton(child: avatar, tooltip: ''),
    IconButton(
      onPressed: () {},
      tooltip: '',
      icon: Icon(Icons.book, semanticLabel: close),
    ),
    FloatingActionButton.extended(
      onPressed: () {},
      label: Text(close),
      tooltip: '',
    ),
  ],
);
''');
  }

  Future<void> test_empty_tooltip_next_to_unlabeled_icon_flagged() async {
    await assertDiagnosticsInRanges('''
import 'package:flutter/material.dart';

class AppIcon extends StatelessWidget {
  const AppIcon({super.key, String? semanticLabel});
}

Widget test(Widget icon) => Column(
  children: [
    IconButton(onPressed: () {}, icon: AppIcon(), tooltip: /*[0*/''/*0]*/),
    IconButton(onPressed: () {}, icon: icon, tooltip: /*[1*/''/*1]*/),
    IconButton(
      onPressed: () {},
      icon: AppIcon(semanticLabel: /*[2*/''/*2]*/),
      tooltip: /*[3*/''/*3]*/,
    ),
  ],
);
''');
  }

  Future<void> test_empty_tooltip_next_to_labeled_icon_ignored() async {
    await assertNoDiagnostics('''
import 'package:flutter/material.dart';

class AppIcon extends StatelessWidget {
  const AppIcon({super.key, String? semanticLabel});
}

Widget test(String close) => IconButton(
  onPressed: () {},
  icon: AppIcon(semanticLabel: close),
  tooltip: '',
);
''');
  }

  Future<void> test_empty_tooltip_in_labeled_ancestor_ignored() async {
    await assertNoDiagnostics('''
import 'package:flutter/material.dart';

Widget test(String close) => Column(
  children: [
    Semantics(
      label: close,
      child: IconButton(onPressed: () {}, icon: Icon(Icons.book), tooltip: ''),
    ),
    Tooltip(
      message: close,
      child: IconButton(onPressed: () {}, icon: Icon(Icons.book), tooltip: ''),
    ),
  ],
);
''');
  }

  Future<void> test_empty_tooltip_in_empty_labeled_ancestor_flagged() async {
    await assertDiagnosticsInRanges('''
import 'package:flutter/material.dart';

Widget test() => Semantics(
  label: /*[0*/''/*0]*/,
  child: IconButton(
    onPressed: () {},
    icon: Icon(Icons.book),
    tooltip: /*[1*/''/*1]*/,
  ),
);
''');
  }

  Future<void> test_empty_tooltip_next_to_label_ignored() async {
    await assertNoDiagnostics('''
import 'package:flutter/material.dart';

class NavigationDestination extends StatelessWidget {
  const NavigationDestination({
    super.key,
    required Widget icon,
    required String label,
    String? tooltip,
  });
}

final destination = NavigationDestination(
  icon: Icon(Icons.book),
  label: 'Home',
  tooltip: '',
);

final NavigationDestination shorthand = .new(
  icon: Icon(Icons.book),
  label: 'Home',
  tooltip: '',
);
''');
  }

  Future<void> test_empty_tooltip_next_to_empty_label_flagged() async {
    await assertDiagnosticsInRanges('''
import 'package:flutter/material.dart';

class NavigationDestination extends StatelessWidget {
  const NavigationDestination({
    super.key,
    required Widget icon,
    required String label,
    String? tooltip,
  });
}

final destination = NavigationDestination(
  icon: Icon(Icons.book),
  label: '',
  tooltip: [!''!],
);
''');
  }

  Future<void> test_semantics_label_flagged() async {
    await assertDiagnosticsInRanges('''
import 'package:flutter/widgets.dart';

Widget test(Widget child) => Column(
  children: [
    Semantics(label: /*[0*/''/*0]*/, child: child),
    Semantics.fromProperties(
      properties: SemanticsProperties(label: /*[1*/''/*1]*/),
      child: child,
    ),
    Semantics.fromProperties(
      properties: .new(label: /*[2*/''/*2]*/),
      child: child,
    ),
  ],
);
''');
  }

  Future<void> test_branches_flagged() async {
    await assertDiagnosticsInRanges('''
import 'package:flutter/widgets.dart';

Widget test(bool decorative, String logo, String? label, int count) => Column(
  children: [
    Text('', semanticsLabel: decorative ? /*[0*/''/*0]*/ : logo),
    Text('', semanticsLabel: label ?? /*[1*/''/*1]*/),
    Text('', semanticsLabel: (/*[2*/''/*2]*/)),
    Text(
      '',
      semanticsLabel: switch (count) {
        0 => /*[3*/''/*3]*/,
        _ => logo,
      },
    ),
  ],
);
''');
  }

  Future<void> test_non_empty_and_interpolated_labels_ignored() async {
    await assertNoDiagnostics(r'''
import 'package:flutter/widgets.dart';

Widget test(String logo, int count) => Column(
  children: [
    Text('', semanticsLabel: logo),
    Text('', semanticsLabel: '$count'),
    Text('', semanticsLabel: null),
    Semantics(label: 'Logo'),
  ],
);
''');
  }

  Future<void> test_other_empty_semantics_arguments_ignored() async {
    await assertNoDiagnostics('''
import 'package:flutter/widgets.dart';

class Chip {
  const Chip({String? label});
}

final chip = Chip(label: '');
final semantics = Semantics(hint: '', value: '');
''');
  }
}
