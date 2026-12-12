import 'package:desks/core/database/app_database.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated_migrations/schema.dart';

void main() {
  group('Drift schema snapshot & migration verification', () {
    test('AppDatabase matches drift_schemas/drift_schema_v1.json (tables and indexes)', () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(1);
      final database = AppDatabase(schema.newConnection());
      addTearDown(database.close);

      await verifier.migrateAndValidate(database, 1);
    });

    test(
      'validateDatabaseSchema confirms runtime schema matches AppDatabase',
      () async {
        final verifier = SchemaVerifier(GeneratedHelper());
        final connection = await verifier.startAt(1);
        final database = AppDatabase(connection);
        addTearDown(database.close);

        await database.validateDatabaseSchema();
      },
    );
  });
}
