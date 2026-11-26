import 'dart:io';

import 'package:retroquiz/data/official_questions.dart';

const tables = {
  'Música': 'questions_music',
  'Videojuegos': 'questions_gaming',
  'Cine': 'questions_cinema',
  'Historia': 'questions_history',
  'Ciencias': 'questions_science',
  'Geografía': 'questions_geography',
};

String literal(String value) => "'${value.replaceAll("'", "''")}'";

void main(List<String> args) {
  final sql = StringBuffer(
    '-- Generado por dart run tool/generate_question_migration.dart\n'
    '-- Fuente: lib/data/official_questions.dart\n'
    "begin;\n\nset local standard_conforming_strings = on;\n\n",
  );
  final selects = <String>[];
  for (final MapEntry(key: category, value: table) in tables.entries) {
    final questions = questionsData
        .where((q) => q.category == category)
        .toList();
    final start = literal(questions.first.id);
    final end = literal(questions.last.id);
    sql.writeln('''
create table public.$table (
  id text primary key check (id ~ '^[0-9]{3}\$' and id between $start and $end),
  question_text text not null check (length(trim(question_text)) > 0),
  options text[] not null check (
    array_ndims(options) = 1 and array_lower(options, 1) = 1 and cardinality(options) = 4
    and coalesce(length(trim(options[1])), 0) > 0
    and coalesce(length(trim(options[2])), 0) > 0
    and coalesce(length(trim(options[3])), 0) > 0
    and coalesce(length(trim(options[4])), 0) > 0
    and options[1] not in (options[2], options[3], options[4])
    and options[2] not in (options[3], options[4])
    and options[3] <> options[4]
  ),
  correct_answer_index integer not null check (correct_answer_index between 0 and 3)
);

alter table public.$table enable row level security;
revoke all on public.$table from public, anon, authenticated;
grant select on public.$table to authenticated;
create policy "Read questions" on public.$table
  for select to authenticated using (true);

insert into public.$table (id, question_text, options, correct_answer_index)
values''');
    sql.writeln(
      questions
          .map((q) {
            final options = q.options.map(literal).join(', ');
            return '  (${literal(q.id)}, ${literal(q.text)}, '
                'array[$options], ${q.correctAnswerIndex})';
          })
          .join(',\n'),
    );
    sql.writeln('on conflict (id) do nothing;\n');
    selects.add(
      'select id, ${literal(category)}::text as category, question_text, options, '
      'correct_answer_index\nfrom public.$table',
    );
  }
  sql.writeln('''
create view public.question_bank with (security_invoker = true) as
${selects.join('\nunion all\n')};

revoke all on public.question_bank from public, anon, authenticated;
grant select on public.question_bank to authenticated;

commit;''');
  final file = File('supabase/migrations/007_question_bank.sql');
  if (args.contains('--check')) {
    if (!file.existsSync() ||
        file.readAsStringSync().replaceAll('\r\n', '\n') != sql.toString()) {
      stderr.writeln('007_question_bank.sql no coincide con el banco oficial.');
      exitCode = 1;
    }
  } else {
    file.writeAsStringSync(sql.toString());
  }
}
