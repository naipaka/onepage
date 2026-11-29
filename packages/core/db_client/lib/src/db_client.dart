import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'db_client.steps.dart';
import 'models/diary.dart';
import 'tables/tables.dart';

part 'db_client.g.dart';

/// {@template db_client.DbClient}
/// This class represents the database client and provides methods to interact
/// with the database.
/// {@endtemplate}
@DriftDatabase(tables: [Diaries, DiaryImages])
class DbClient extends _$DbClient {
  /// {@macro db_client.DbClient}
  ///
  /// This constructor initializes the database connection using the
  /// [_openConnection] method.
  new([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 4;

  /// Opens a connection to the database.
  ///
  /// This method returns a [QueryExecutor] that is used to interact with the
  /// database. The database is named 'onepage'.
  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'onepage',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }

  /// Migrates the database to the latest version.
  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onUpgrade: stepByStep(
        from1To2: (m, scheme) async {
          await m.createIndex(scheme.idxDiariesDate);
        },
        from2To3: (m, schema) async {
          await m.createTable(schema.diaryImages);
          await m.createIndex(schema.idxDiaryImagesDiaryId);
        },
        from3To4: (m, schema) async {
          await m.alterTable(
            TableMigration(
              schema.diaryImages,
              newColumns: [schema.diaryImages.fileName],
            ),
          );
        },
      ),
    );
  }

  /// Writes the database to a file.
  ///
  /// This method takes a [filePath] as a parameter and writes the database to
  /// the specified file.
  Future<void> writeBackupToFile({required String filePath}) async {
    await customStatement('VACUUM INTO ?', [filePath]);
  }

  /// Adds a diary entry to the database.
  ///
  /// This method takes [content] and [date] as parameters and inserts
  /// a new diary entry into the 'diaries' table.
  /// It returns the inserted diary entry.
  Future<DiaryEntry> insertDiary({
    required String content,
    required DateTime date,
  }) {
    final diary = DiariesCompanion(content: Value(content), date: Value(date));
    return into(diaries).insertReturning(diary);
  }

  /// Retrieves diary entries from the database within a specified date range.
  ///
  /// This method takes two [DateTime] objects, [from] and [to], as parameters
  /// and returns a list of [Diary] objects that fall within the specified date
  /// range.
  Future<List<Diary>> getDiaries({
    required DateTime from,
    required DateTime to,
  }) async {
    final query = select(diaries).join([
      leftOuterJoin(diaryImages, diaryImages.diaryId.equalsExp(diaries.id)),
    ])..where(diaries.date.isBetweenValues(from, to));

    final results = await query.get();

    // Group images by diary entry
    final groupedMap = <int, ({DiaryEntry entry, List<DiaryImage> images})>{};

    for (final row in results) {
      final entry = row.readTable(diaries);
      final image = row.readTableOrNull(diaryImages);

      if (groupedMap.containsKey(entry.id)) {
        // Add image to existing entry's images list
        if (image != null) {
          groupedMap[entry.id]!.images.add(image);
        }
      } else {
        // Create new grouped entry with images list
        groupedMap[entry.id] = (
          entry: entry,
          images: image != null ? [image] : <DiaryImage>[],
        );
      }
    }

    return groupedMap.values
        .map((record) => Diary(entry: record.entry, images: record.images))
        .toList();
  }

  /// Retrieves the diary entry for [date].
  ///
  /// Returns `null` when no diary entry has that date. When several have it,
  /// returns the one inserted first.
  Future<DiaryEntry?> getDiaryByDate({required DateTime date}) {
    final query = select(diaries)
      ..where((tbl) => tbl.date.equals(date))
      ..orderBy([(tbl) => OrderingTerm.asc(tbl.id)])
      ..limit(1);
    return query.getSingleOrNull();
  }

  /// Updates a diary entry in the database.
  ///
  /// This method takes an integer [id] and [content] as parameters.
  /// It updates the diary with the specified ID using the provided content.
  /// It returns the number of rows affected.
  Future<int> updateDiary({required int id, required String content}) {
    final query = update(diaries)..where((tbl) => tbl.id.equals(id));
    final diary = DiariesCompanion(content: Value(content));
    return query.write(diary);
  }

  /// Searches diary entries by content.
  ///
  /// This method takes a [searchTerm] parameter and searches for diary entries
  /// that contain the search term in their content. The search ignores the
  /// case of ASCII letters, and every other character of the term matches only
  /// itself. Returns a list of [DiaryEntry] objects ordered by date in
  /// descending order.
  Future<List<DiaryEntry>> searchDiaries({
    required String searchTerm,
    int? limit,
    int? offset,
  }) {
    final query = select(diaries)
      ..where((tbl) => tbl.content.containsText(searchTerm))
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.date)]);
    if (limit != null) {
      query.limit(limit, offset: offset);
    }
    return query.get();
  }

  /// Returns the diary entries of [ids] whose content contains [searchTerm],
  /// matching it as [searchDiaries] does.
  ///
  /// Returns the entries in no particular order.
  Future<List<DiaryEntry>> searchDiariesByIdIn({
    required Iterable<int> ids,
    required String searchTerm,
  }) {
    final query = select(diaries)
      ..where((tbl) => tbl.id.isIn(ids) & tbl.content.containsText(searchTerm));
    return query.get();
  }

  /// Counts unique days with diary entries containing non-empty content within
  /// a date range.
  ///
  /// This method takes two [DateTime] objects, [from] and [to], as parameters
  /// and returns the count of unique days that have diary entries with
  /// non-empty content within the specified date range.
  Future<int> countUniqueDaysWithContentInRange({
    required DateTime from,
    required DateTime to,
  }) async {
    final countExpr = countAll();
    final query = selectOnly(diaries)
      ..addColumns([countExpr])
      ..where(
        diaries.date.isBetweenValues(from, to) &
            diaries.content.isNotValue('') &
            const CustomExpression<bool>("TRIM(content, ' \t\n\r') != ''"),
      );

    final result = await query.getSingle();
    return result.read(countExpr) ?? 0;
  }

  /// Adds a diary image entry to the database.
  ///
  /// This method takes [diaryId] and [fileName] as parameters and inserts
  /// a new diary image entry into the 'diary_images' table.
  /// It returns the inserted diary image entry.
  Future<DiaryImage> insertDiaryImage({
    required int diaryId,
    required String fileName,
  }) {
    final diaryImage = DiaryImagesCompanion(
      diaryId: Value(diaryId),
      fileName: Value(fileName),
    );
    return into(diaryImages).insertReturning(diaryImage);
  }

  /// Deletes a diary image entry from the database.
  ///
  /// This method takes an integer [id] as a parameter and deletes
  /// the diary image with the specified ID.
  /// It returns the name of the deleted image's file, if it has one.
  Future<String?> deleteDiaryImage({required int id}) async {
    final query = delete(diaryImages)..where((tbl) => tbl.id.equals(id));
    final deleted = await query.goAndReturn();
    return deleted.firstOrNull?.fileName;
  }

  /// Returns the names of all photo files referenced by diary images.
  Future<Set<String>> getDiaryImageFileNames() async {
    final query = selectOnly(diaryImages)
      ..addColumns([diaryImages.fileName])
      ..where(diaryImages.fileName.isNotNull());
    final rows = await query.get();
    return rows.map((row) => row.read(diaryImages.fileName)!).toSet();
  }

  /// Returns the diary images whose photo data is outside the app.
  ///
  /// These images only refer to a photo in the device's photo library by its
  /// [DiaryImage.photoId], and have no [DiaryImage.fileName]. Images of newer
  /// diaries come first.
  Future<List<DiaryImage>> getExternalDiaryImages() {
    final query =
        select(diaryImages).join([
            innerJoin(diaries, diaries.id.equalsExp(diaryImages.diaryId)),
          ])
          ..where(
            diaryImages.fileName.isNull() & diaryImages.photoId.isNotNull(),
          )
          ..orderBy([OrderingTerm.desc(diaries.date)]);
    return query.map((row) => row.readTable(diaryImages)).get();
  }

  /// Deletes the diary images whose photo data is outside the app.
  ///
  /// The photos in the device's photo library are not touched.
  Future<void> deleteExternalDiaryImages() async {
    final query = delete(diaryImages)
      ..where((tbl) => tbl.fileName.isNull() & tbl.photoId.isNotNull());
    await query.go();
  }

  /// Stores [fileName] as the photo file of the diary image [id].
  Future<void> setDiaryImageFileName({
    required int id,
    required String fileName,
  }) async {
    final query = update(diaryImages)..where((tbl) => tbl.id.equals(id));
    await query.write(DiaryImagesCompanion(fileName: Value(fileName)));
  }
}

extension on Expression<String> {
  /// Whether this contains [text], ignoring the case of ASCII letters.
  Expression<bool> containsText(String text) {
    final position = FunctionCallExpression<int>('instr', [
      lower(),
      Variable(text).lower(),
    ]);
    return position.isBiggerThanValue(0);
  }
}
